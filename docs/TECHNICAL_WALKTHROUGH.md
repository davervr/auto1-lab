# AUTO1 Production Lab - Complete Technical Walkthrough
## Understanding Every Component and Why It's There

---

# PART 1: TERRAFORM - INFRASTRUCTURE AS CODE

## Why Terraform?

**Interview Question:** "Why do you use Terraform instead of manual AWS console or CloudFormation?"

**Your Answer:**
> "We use Terraform for several reasons:
> 1. **Multi-cloud support** - Same tool works for AWS, GCP, Azure. AUTO1 mentions both AWS and GCP in the job description.
> 2. **State management** - Terraform tracks what exists vs what's defined, making changes predictable.
> 3. **Plan before apply** - We see exactly what will change before making changes.
> 4. **Modular** - We can create reusable modules (VPC, EKS, etc.) used across environments.
> 5. **Community** - Large ecosystem of providers and modules.
> 
> CloudFormation is AWS-only. Ansible is better for configuration, not provisioning. Terraform is the right tool for infrastructure provisioning."

---

## Terraform State in S3 - Detailed Explanation

### The Problem Without Remote State

```
PROBLEM: Local State File

Developer A                     Developer B
    │                               │
    ▼                               ▼
terraform.tfstate (local)      terraform.tfstate (local)
    │                               │
    │  Both have different          │
    │  versions of state!           │
    ▼                               ▼
terraform apply                terraform apply
    │                               │
    └───────────┬───────────────────┘
                │
                ▼
         💥 CONFLICT!
         Resources overwritten
         State corrupted
```

### The Solution: S3 Backend with DynamoDB Locking

```
SOLUTION: Remote State with Locking

Developer A                     Developer B
    │                               │
    ▼                               ▼
terraform apply                terraform apply
    │                               │
    │                               │
    ▼                               ▼
┌─────────────────────────────────────────────────────┐
│                    DynamoDB                          │
│              (auto1-lab-terraform-locks)             │
│                                                      │
│   Developer A acquires lock                          │
│   Developer B waits...                               │
│                                                      │
└─────────────────────────────────────────────────────┘
                    │
                    ▼
┌─────────────────────────────────────────────────────┐
│                      S3 Bucket                       │
│          (auto1-lab-terraform-state-xxx)             │
│                                                      │
│   terraform.tfstate                                  │
│   ├── Versioning enabled (can rollback)             │
│   ├── Encryption (AES256)                           │
│   └── Single source of truth                        │
│                                                      │
└─────────────────────────────────────────────────────┘
```

### Bootstrap Code Explained

```hcl
# terraform/bootstrap/main.tf

# S3 Bucket for State
resource "aws_s3_bucket" "terraform_state" {
  bucket = "auto1-lab-terraform-state-${data.aws_caller_identity.current.account_id}"
  
  # WHY: Include account ID to ensure globally unique bucket name
  # S3 bucket names must be unique across ALL AWS accounts
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"
  }
  
  # WHY: If someone corrupts the state, we can restore previous version
  # This has saved us multiple times in production
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  # WHY: State file contains sensitive data (resource IDs, sometimes secrets)
  # Encryption at rest is a security requirement
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  
  # WHY: State file should NEVER be public
  # Contains infrastructure details an attacker could exploit
}

# DynamoDB for Locking
resource "aws_dynamodb_table" "terraform_locks" {
  name         = "auto1-lab-terraform-locks"
  billing_mode = "PAY_PER_REQUEST"  # No capacity planning needed
  hash_key     = "LockID"
  
  # WHY: Prevents concurrent terraform apply
  # Without this, two people could modify infrastructure simultaneously
  # causing conflicts and potential outages
}
```

**Interview Question:** "What happens if two engineers run terraform apply at the same time?"

**Your Answer:**
> "With DynamoDB locking, the first one acquires a lock. The second one sees 'Error acquiring state lock' and has to wait. This prevents race conditions where both might try to modify the same resource. The lock includes who holds it and when it was acquired, so we can investigate if needed. If someone's terraform crashes, we can force-unlock, but we investigate first."

---

## VPC Architecture Explained

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                                    VPC                                           │
│                               (10.0.0.0/16)                                      │
│                                                                                  │
│  WHY /16? Gives us 65,536 IP addresses. Enough for growth.                      │
│  Too small = can't add resources later. Too large = wasted address space.       │
│                                                                                  │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                         PUBLIC SUBNETS                                   │   │
│  │                                                                          │   │
│  │   ┌─────────────────────┐    ┌─────────────────────┐                   │   │
│  │   │  10.0.1.0/24 (AZ-a) │    │  10.0.2.0/24 (AZ-b) │                   │   │
│  │   │                     │    │                     │                   │   │
│  │   │  • NAT Gateway      │    │  • (Redundancy)     │                   │   │
│  │   │  • Load Balancers   │    │  • Load Balancers   │                   │   │
│  │   │  • Bastion (if any) │    │                     │                   │   │
│  │   └─────────────────────┘    └─────────────────────┘                   │   │
│  │                                                                          │   │
│  │   WHY PUBLIC SUBNETS?                                                   │   │
│  │   • Resources that need direct internet access                          │   │
│  │   • Load balancers that receive external traffic                        │   │
│  │   • NAT Gateway (needs public IP to route private subnet traffic)       │   │
│  │                                                                          │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                         PRIVATE SUBNETS                                  │   │
│  │                                                                          │   │
│  │   ┌─────────────────────┐    ┌─────────────────────┐                   │   │
│  │   │ 10.0.10.0/24 (AZ-a) │    │ 10.0.11.0/24 (AZ-b) │                   │   │
│  │   │                     │    │                     │                   │   │
│  │   │  • EKS Worker Nodes │    │  • EKS Worker Nodes │                   │   │
│  │   │  • Databases        │    │  • Databases        │                   │   │
│  │   │  • Internal services│    │  • Internal services│                   │   │
│  │   └─────────────────────┘    └─────────────────────┘                   │   │
│  │                                                                          │   │
│  │   WHY PRIVATE SUBNETS?                                                  │   │
│  │   • No direct internet access = more secure                             │   │
│  │   • Attackers can't reach these directly                                │   │
│  │   • Outbound traffic goes through NAT (can be logged/controlled)        │   │
│  │                                                                          │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
│                              ROUTING                                             │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                                                                          │   │
│  │   Public Subnet Route Table:                                            │   │
│  │   ├── 10.0.0.0/16 → local (VPC internal)                               │   │
│  │   └── 0.0.0.0/0   → Internet Gateway (direct internet)                 │   │
│  │                                                                          │   │
│  │   Private Subnet Route Table:                                           │   │
│  │   ├── 10.0.0.0/16 → local (VPC internal)                               │   │
│  │   └── 0.0.0.0/0   → NAT Gateway (outbound only, no inbound)            │   │
│  │                                                                          │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "Why do you use private subnets for EKS nodes?"

**Your Answer:**
> "Security. EKS worker nodes don't need direct internet access. They pull container images through NAT, and the Kubernetes API is accessed through the EKS endpoint. By putting them in private subnets:
> 1. No public IPs exposed - attackers can't SSH directly to nodes
> 2. All outbound traffic goes through NAT - we can monitor/log it
> 3. Inbound traffic only comes through Load Balancers - controlled entry points
> 
> The only things in public subnets are NAT Gateways and Load Balancers - resources that NEED public IPs."

**Interview Question:** "Why two subnets in different AZs?"

**Your Answer:**
> "High availability. If us-east-1a goes down (and AZ failures do happen), our workloads in us-east-1b continue running. EKS requires subnets in at least 2 AZs for the control plane. For production at AUTO1's scale, I'd use 3 AZs for even better resilience."

---

## EKS Cluster Explained

```hcl
# terraform/main.tf

resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  role_arn = aws_iam_role.eks_cluster.arn
  version  = "1.28"
  
  # WHY version 1.28?
  # - Current stable version
  # - Not bleeding edge (1.29) to avoid bugs
  # - Not too old (security patches)
  # - Always stay within 2 versions of latest for support
  
  vpc_config {
    subnet_ids = concat(
      aws_subnet.public[*].id, 
      aws_subnet.private[*].id
    )
    
    # WHY both public and private?
    # - Control plane needs to communicate with nodes in private
    # - Load balancers created in public subnets
    # - EKS figures out which to use based on tags
    
    endpoint_private_access = true
    endpoint_public_access  = true
    
    # WHY both?
    # - Private: nodes communicate with API server internally
    # - Public: we can run kubectl from our laptops
    # - In production, might disable public and use VPN/bastion
  }
}

resource "aws_eks_node_group" "main" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.cluster_name}-nodes"
  node_role_arn   = aws_iam_role.eks_nodes.arn
  subnet_ids      = aws_subnet.private[*].id  # Nodes in PRIVATE subnets only
  
  instance_types = ["t3.xlarge"]  # 4 vCPU, 16GB RAM
  
  # WHY t3.xlarge?
  # - Elasticsearch needs memory (at least 2GB heap per node)
  # - 3 ES pods × 2GB = 6GB minimum just for ES
  # - Plus Kafka, Logstash, Kibana, Jenkins, system pods
  # - 16GB gives us headroom
  # - 4 vCPU handles the CPU needs
  
  scaling_config {
    desired_size = 3
    max_size     = 4
    min_size     = 2
  }
  
  # WHY 3 nodes?
  # - ES needs 3 nodes for proper cluster (quorum for master election)
  # - Spread across AZs for HA
  # - min_size = 2 means cluster survives 1 node failure
  # - max_size = 4 allows scaling if needed
}
```

**Interview Question:** "How do you decide on EKS node instance types?"

**Your Answer:**
> "I calculate based on workload requirements:
> 1. List all pods and their resource requests
> 2. Add up memory and CPU needs
> 3. Add 20-30% headroom for system pods and bursting
> 4. Choose instance type that fits
> 
> For this ES cluster: 3 ES pods (2GB each) + Kafka (1GB) + Logstash (1GB) + Kibana (1GB) + Jenkins (1GB) + system overhead = ~12GB minimum. t3.xlarge with 16GB gives us comfortable headroom. If we were running more services, I'd go to t3.2xlarge or consider memory-optimized instances (r5) for ES-heavy workloads."

---

## IAM Roles Explained

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                              IAM ARCHITECTURE                                    │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  PRINCIPLE: Least Privilege                                                      │
│  Each component gets ONLY the permissions it needs, nothing more.               │
│                                                                                  │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                        EKS CLUSTER ROLE                                  │   │
│  │                   (auto1-lab-cluster-role)                               │   │
│  │                                                                          │   │
│  │   Trust Policy: eks.amazonaws.com can assume this role                  │   │
│  │                                                                          │   │
│  │   Attached Policies:                                                    │   │
│  │   └── AmazonEKSClusterPolicy                                           │   │
│  │       • Create/manage ENIs for pod networking                           │   │
│  │       • Manage security groups                                          │   │
│  │       • Describe EC2 resources                                          │   │
│  │                                                                          │   │
│  │   WHY? EKS control plane needs to manage networking                     │   │
│  │   for pods, create load balancers, etc.                                 │   │
│  │                                                                          │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                        EKS NODE ROLE                                     │   │
│  │                    (auto1-lab-node-role)                                 │   │
│  │                                                                          │   │
│  │   Trust Policy: ec2.amazonaws.com can assume this role                  │   │
│  │                                                                          │   │
│  │   Attached Policies:                                                    │   │
│  │   ├── AmazonEKSWorkerNodePolicy                                        │   │
│  │   │   • Describe cluster, connect to EKS API                           │   │
│  │   │                                                                      │   │
│  │   ├── AmazonEKS_CNI_Policy                                             │   │
│  │   │   • Manage pod networking (assign IPs to pods)                     │   │
│  │   │                                                                      │   │
│  │   ├── AmazonEC2ContainerRegistryReadOnly                               │   │
│  │   │   • Pull container images from ECR                                  │   │
│  │   │                                                                      │   │
│  │   └── Custom: S3 Access for ES Snapshots                               │   │
│  │       • s3:GetObject, PutObject, DeleteObject, ListBucket              │   │
│  │       • Resource: only our snapshot bucket                              │   │
│  │                                                                          │   │
│  │   WHY custom S3 policy?                                                 │   │
│  │   ES pods need to write snapshots to S3. Instead of using              │   │
│  │   access keys (security risk), pods inherit node's IAM role.           │   │
│  │                                                                          │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "How do your ES pods access S3 for snapshots?"

**Your Answer:**
> "We use IAM roles for service accounts, or in simpler setups, the node's IAM role. The EKS node role has a policy allowing S3 access to specifically our snapshot bucket - not all buckets, just the one we need. 
> 
> This is better than:
> 1. Hardcoding AWS access keys in pod (security nightmare)
> 2. Using instance metadata service v1 (vulnerable to SSRF)
> 
> The pod inherits permissions from the node role automatically. No credentials to manage or rotate."

---

# PART 2: KUBERNETES - CONTAINER ORCHESTRATION

## Why Kubernetes?

**Interview Question:** "Why Kubernetes instead of ECS or just Docker on EC2?"

**Your Answer:**
> "Kubernetes provides:
> 1. **Declarative configuration** - I define desired state, K8s makes it happen
> 2. **Self-healing** - Pod dies, K8s restarts it automatically
> 3. **Rolling updates** - Zero-downtime deployments
> 4. **Service discovery** - Pods find each other by name
> 5. **Scaling** - Horizontal pod autoscaling built-in
> 6. **Portable** - Same manifests work on EKS, GKE, on-prem
> 
> ECS is simpler but AWS-only. For AUTO1 which uses both AWS and GCP, Kubernetes skills transfer across clouds. Also, the job description specifically mentions Kubernetes."

---

## StatefulSet vs Deployment - Critical Concept

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                     DEPLOYMENT vs STATEFULSET                                    │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  DEPLOYMENT (Stateless Apps)                                                    │
│  ─────────────────────────────                                                  │
│                                                                                  │
│  Use for: Kibana, Logstash, Jenkins, web apps                                  │
│                                                                                  │
│  Characteristics:                                                               │
│  ├── Pods are interchangeable (any pod can handle any request)                 │
│  ├── Pod names are random: kibana-7f8b9c6d4-xk2nm                              │
│  ├── Pods can be created/destroyed in any order                                │
│  ├── No stable storage (or shared storage)                                     │
│  └── Scaling is simple: just add more identical pods                           │
│                                                                                  │
│  Example:                                                                        │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │  Deployment: kibana (replicas: 2)                                        │   │
│  │                                                                          │   │
│  │  ┌──────────────────┐    ┌──────────────────┐                          │   │
│  │  │ kibana-7f8b9c6d4 │    │ kibana-7f8b9c6d4 │                          │   │
│  │  │     -xk2nm       │    │     -p8j3k       │                          │   │
│  │  │                  │    │                  │                          │   │
│  │  │  (Any pod can    │    │  (Identical,     │                          │   │
│  │  │   serve request) │    │   interchangeable│                          │   │
│  │  └──────────────────┘    └──────────────────┘                          │   │
│  │                                                                          │   │
│  │  If one dies, K8s creates a NEW pod with NEW name.                      │   │
│  │  No problem - they're stateless.                                        │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
│                                                                                  │
│  STATEFULSET (Stateful Apps)                                                    │
│  ────────────────────────────                                                   │
│                                                                                  │
│  Use for: Elasticsearch, Kafka, databases, anything with persistent data       │
│                                                                                  │
│  Characteristics:                                                               │
│  ├── Pods have STABLE identities: elasticsearch-0, elasticsearch-1, etc.       │
│  ├── Pods are created in ORDER: 0 first, then 1, then 2                        │
│  ├── Pods are deleted in REVERSE order: 2 first, then 1, then 0               │
│  ├── Each pod has its OWN persistent volume                                    │
│  └── Pods can find each other by predictable DNS names                         │
│                                                                                  │
│  Example:                                                                        │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │  StatefulSet: elasticsearch (replicas: 3)                                │   │
│  │                                                                          │   │
│  │  ┌────────────────┐  ┌────────────────┐  ┌────────────────┐            │   │
│  │  │elasticsearch-0 │  │elasticsearch-1 │  │elasticsearch-2 │            │   │
│  │  │                │  │                │  │                │            │   │
│  │  │  DNS: es-0.    │  │  DNS: es-1.    │  │  DNS: es-2.    │            │   │
│  │  │  es-headless   │  │  es-headless   │  │  es-headless   │            │   │
│  │  │                │  │                │  │                │            │   │
│  │  │  PVC: data-0   │  │  PVC: data-1   │  │  PVC: data-2   │            │   │
│  │  │  (20GB EBS)    │  │  (20GB EBS)    │  │  (20GB EBS)    │            │   │
│  │  └────────────────┘  └────────────────┘  └────────────────┘            │   │
│  │                                                                          │   │
│  │  If elasticsearch-1 dies:                                               │   │
│  │  - K8s creates NEW pod named elasticsearch-1 (same name!)               │   │
│  │  - NEW pod mounts SAME PVC (data-1)                                     │   │
│  │  - Data survives! Pod rejoins cluster with same identity.               │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "Why StatefulSet for Elasticsearch?"

**Your Answer:**
> "Elasticsearch nodes need three things that only StatefulSet provides:
> 
> 1. **Stable network identity** - ES nodes discover each other by hostname. If elasticsearch-1 becomes elasticsearch-xyz after restart, cluster formation breaks. StatefulSet guarantees elasticsearch-1 stays elasticsearch-1.
> 
> 2. **Stable storage** - Each ES node has its own data. If the pod restarts, it MUST get the same volume back, not a new empty one. StatefulSet binds each pod to its specific PVC.
> 
> 3. **Ordered operations** - When scaling down, we want to remove the newest node first (elasticsearch-2 before elasticsearch-1). This gives the cluster time to rebalance data. StatefulSet handles this automatically.
> 
> Deployment would create random pod names, possibly mount wrong volumes, and create/delete pods in random order - disaster for a database."

---

## Kubernetes Services Explained

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                           KUBERNETES SERVICES                                    │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  THREE TYPES WE USE:                                                            │
│                                                                                  │
│  1. ClusterIP (Internal only)                                                   │
│  ─────────────────────────────                                                  │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │  Service: elasticsearch                                                  │   │
│  │  Type: ClusterIP                                                         │   │
│  │  Port: 9200                                                              │   │
│  │                                                                          │   │
│  │  DNS: elasticsearch.observability.svc.cluster.local                     │   │
│  │  Or just: elasticsearch.observability (within cluster)                  │   │
│  │  Or just: elasticsearch (within same namespace)                         │   │
│  │                                                                          │   │
│  │  WHO CAN ACCESS: Only pods inside the cluster                           │   │
│  │  USE FOR: Internal services that don't need external access             │   │
│  │                                                                          │   │
│  │       ┌──────────┐                                                       │   │
│  │       │ Logstash │──── elasticsearch:9200 ────▶ ┌─────────────────┐     │   │
│  │       │   Pod    │                              │ elasticsearch-0 │     │   │
│  │       └──────────┘                              │ elasticsearch-1 │     │   │
│  │                                                  │ elasticsearch-2 │     │   │
│  │       ┌──────────┐                              └─────────────────┘     │   │
│  │       │  Kibana  │──── elasticsearch:9200 ────▶      (load balanced)    │   │
│  │       │   Pod    │                                                       │   │
│  │       └──────────┘                                                       │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
│                                                                                  │
│  2. Headless Service (Direct pod access)                                        │
│  ───────────────────────────────────────                                        │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │  Service: elasticsearch-headless                                         │   │
│  │  Type: ClusterIP                                                         │   │
│  │  ClusterIP: None  ← THIS MAKES IT HEADLESS                              │   │
│  │                                                                          │   │
│  │  DNS returns ALL pod IPs instead of single service IP                   │   │
│  │                                                                          │   │
│  │  WHY? ES nodes need to discover EACH OTHER, not a load balancer.        │   │
│  │  elasticsearch-0 needs to connect directly to elasticsearch-1.          │   │
│  │                                                                          │   │
│  │  DNS resolution:                                                         │   │
│  │  elasticsearch-0.elasticsearch-headless.observability → 10.0.10.15      │   │
│  │  elasticsearch-1.elasticsearch-headless.observability → 10.0.11.23      │   │
│  │  elasticsearch-2.elasticsearch-headless.observability → 10.0.10.47      │   │
│  │                                                                          │   │
│  │  ES config uses these DNS names for cluster discovery.                  │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
│                                                                                  │
│  3. LoadBalancer (External access)                                              │
│  ─────────────────────────────────                                              │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │  Service: kibana                                                         │   │
│  │  Type: LoadBalancer                                                      │   │
│  │  Port: 5601                                                              │   │
│  │                                                                          │   │
│  │  In AWS: Creates an Elastic Load Balancer automatically!                │   │
│  │                                                                          │   │
│  │  Internet                                                                │   │
│  │      │                                                                   │   │
│  │      ▼                                                                   │   │
│  │  ┌───────────────────┐                                                  │   │
│  │  │    AWS ELB        │  ← Created automatically by K8s                  │   │
│  │  │ (public DNS name) │                                                  │   │
│  │  └─────────┬─────────┘                                                  │   │
│  │            │                                                             │   │
│  │            ▼                                                             │   │
│  │  ┌─────────────────┐                                                    │   │
│  │  │  Kibana Pod(s)  │                                                    │   │
│  │  └─────────────────┘                                                    │   │
│  │                                                                          │   │
│  │  USE FOR: Services that need external access (Kibana UI, Jenkins UI)   │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "Why do you use a headless service for Elasticsearch?"

**Your Answer:**
> "Elasticsearch nodes need to communicate directly with each other for cluster formation, shard replication, and internal operations. A regular service would load-balance requests across pods, but ES node A needs to talk specifically to ES node B.
> 
> Headless service (clusterIP: None) gives each pod a stable DNS name:
> - elasticsearch-0.elasticsearch-headless
> - elasticsearch-1.elasticsearch-headless
> - etc.
> 
> ES uses these DNS names in discovery.seed_hosts configuration. When elasticsearch-0 starts, it resolves these names to find other nodes and form a cluster."

---

## Persistent Volumes Explained

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                        PERSISTENT STORAGE IN K8S                                 │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  THE PROBLEM:                                                                   │
│  Container filesystems are EPHEMERAL. Pod dies = data gone.                    │
│  Databases need persistent storage that survives pod restarts.                 │
│                                                                                  │
│  THE SOLUTION: PersistentVolume (PV) + PersistentVolumeClaim (PVC)            │
│                                                                                  │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                                                                          │   │
│  │   StatefulSet creates PVC automatically via volumeClaimTemplates        │   │
│  │                                                                          │   │
│  │   volumeClaimTemplates:                                                 │   │
│  │     - metadata:                                                          │   │
│  │         name: data                                                       │   │
│  │       spec:                                                              │   │
│  │         accessModes: ["ReadWriteOnce"]  ← Only one pod can mount        │   │
│  │         storageClassName: gp2           ← AWS EBS storage class          │   │
│  │         resources:                                                       │   │
│  │           requests:                                                      │   │
│  │             storage: 20Gi               ← 20GB per ES node               │   │
│  │                                                                          │   │
│  │   RESULT:                                                                │   │
│  │                                                                          │   │
│  │   ┌──────────────────┐     ┌──────────────────┐                        │   │
│  │   │ PVC: data-       │     │   AWS EBS        │                        │   │
│  │   │ elasticsearch-0  │────▶│   Volume         │                        │   │
│  │   │ (20Gi, gp2)      │     │   (20GB, gp2)    │                        │   │
│  │   └──────────────────┘     └──────────────────┘                        │   │
│  │                                   │                                      │   │
│  │   ┌──────────────────┐           │                                      │   │
│  │   │  elasticsearch-0 │───────────┘                                      │   │
│  │   │      Pod         │  mounted at /usr/share/elasticsearch/data       │   │
│  │   └──────────────────┘                                                  │   │
│  │                                                                          │   │
│  │   If pod dies:                                                          │   │
│  │   1. K8s creates NEW elasticsearch-0 pod                                │   │
│  │   2. PVC still exists (not deleted)                                     │   │
│  │   3. New pod mounts SAME PVC                                            │   │
│  │   4. Data is still there!                                               │   │
│  │                                                                          │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                  │
│  STORAGE CLASSES:                                                               │
│                                                                                  │
│  gp2 (default in EKS)                                                          │
│  ├── AWS EBS General Purpose SSD                                               │
│  ├── Good balance of price/performance                                         │
│  └── Suitable for most workloads                                               │
│                                                                                  │
│  gp3 (newer, better)                                                           │
│  ├── Baseline 3000 IOPS, 125 MB/s                                             │
│  ├── Can provision more IOPS independently of size                            │
│  └── 20% cheaper than gp2                                                      │
│                                                                                  │
│  io1/io2 (high performance)                                                    │
│  ├── For databases needing consistent IOPS                                     │
│  └── More expensive                                                             │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "What happens to ES data if a pod crashes?"

**Your Answer:**
> "The data is safe. Here's why:
> 
> 1. ES data is stored on a PersistentVolume (AWS EBS volume)
> 2. The PVC (claim) is NOT deleted when pod dies
> 3. StatefulSet creates new pod with same name (elasticsearch-1)
> 4. New pod mounts the existing PVC with all the data
> 5. ES node rejoins cluster with its data intact
> 
> This is why StatefulSet is critical - it guarantees elasticsearch-1 always gets the PVC named data-elasticsearch-1, not some random one."

---

# PART 3: DATA PIPELINE - KAFKA TO ELASTICSEARCH

## Why Kafka in the Pipeline?

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                     WHY KAFKA? (Buffer & Decouple)                               │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  WITHOUT KAFKA (Direct to ES):                                                  │
│  ──────────────────────────────                                                 │
│                                                                                  │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐                                    │
│  │ App 1   │    │ App 2   │    │ App 3   │   (800+ microservices at AUTO1)   │
│  └────┬────┘    └────┬────┘    └────┬────┘                                    │
│       │              │              │                                           │
│       └──────────────┼──────────────┘                                          │
│                      │                                                          │
│                      ▼  Direct writes                                           │
│              ┌───────────────┐                                                  │
│              │ Elasticsearch │                                                  │
│              └───────────────┘                                                  │
│                                                                                  │
│  PROBLEMS:                                                                       │
│  1. Traffic spike → ES overwhelmed → bulk rejections → DATA LOSS               │
│  2. ES down for maintenance → all apps fail → OUTAGE                           │
│  3. Can't replay data if ES indexing fails                                      │
│  4. Tight coupling - apps depend directly on ES availability                   │
│                                                                                  │
│                                                                                  │
│  WITH KAFKA (Buffered):                                                         │
│  ─────────────────────                                                          │
│                                                                                  │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐                                    │
│  │ App 1   │    │ App 2   │    │ App 3   │                                    │
│  └────┬────┘    └────┬────┘    └────┬────┘                                    │
│       │              │              │                                           │
│       └──────────────┼──────────────┘                                          │
│                      │                                                          │
│                      ▼  Fast, async writes                                      │
│              ┌───────────────┐                                                  │
│              │     KAFKA     │  ← Buffer (can hold millions of messages)       │
│              │               │                                                  │
│              │  Topics:      │                                                  │
│              │  • app-logs   │                                                  │
│              │  • vehicles   │                                                  │
│              └───────┬───────┘                                                  │
│                      │                                                          │
│                      │  Controlled consumption rate                             │
│                      ▼                                                          │
│              ┌───────────────┐                                                  │
│              │   LOGSTASH    │  ← Consumes at ES's pace                        │
│              └───────┬───────┘                                                  │
│                      │                                                          │
│                      ▼  Bulk writes, back-pressure                              │
│              ┌───────────────┐                                                  │
│              │ Elasticsearch │                                                  │
│              └───────────────┘                                                  │
│                                                                                  │
│  BENEFITS:                                                                       │
│  1. Traffic spike → Kafka absorbs it → Logstash consumes steadily             │
│  2. ES down → messages stay in Kafka → no data loss                            │
│  3. Replay: reset consumer offset to re-process old data                        │
│  4. Loose coupling: apps just write to Kafka, don't care about ES              │
│  5. Multiple consumers: same data can go to ES AND other systems               │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "Why do you put Kafka between your apps and Elasticsearch?"

**Your Answer:**
> "Kafka acts as a buffer and decouples producers from consumers. At AUTO1's scale with 800+ microservices, this is critical because:
> 
> 1. **Handles traffic spikes** - Black Friday, your apps generate 10x normal logs. Without Kafka, ES gets overwhelmed and rejects writes. With Kafka, messages queue up and Logstash processes them at ES's pace.
> 
> 2. **Survives ES maintenance** - When I do rolling upgrades on ES, Kafka holds messages. Nothing is lost.
> 
> 3. **Replay capability** - If I discover a bug in my Logstash pipeline, I can reset the consumer offset and reprocess the last week's data.
> 
> 4. **Multiple consumers** - Same log data can feed ES for search, a security system for alerting, and a data lake for analytics."

---

## Logstash Pipeline - The ETL

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                           LOGSTASH ETL PIPELINE                                  │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  INPUT STAGE (Extract)                                                          │
│  ─────────────────────                                                          │
│                                                                                  │
│  input {                                                                         │
│    kafka {                                                                       │
│      bootstrap_servers => "kafka.data-streaming:9092"                           │
│      topics => ["app-logs", "vehicle-events"]                                   │
│      group_id => "logstash-consumer"                                            │
│      codec => json                                                               │
│      auto_offset_reset => "earliest"                                            │
│    }                                                                             │
│  }                                                                               │
│                                                                                  │
│  WHY these settings?                                                            │
│  • group_id: Kafka tracks what this consumer has processed                      │
│              Multiple Logstash instances share the load                         │
│  • codec => json: Messages are JSON, parse automatically                        │
│  • auto_offset_reset => "earliest": On first run, start from beginning         │
│                                     "latest" would skip old messages            │
│                                                                                  │
│  FILTER STAGE (Transform)                                                       │
│  ────────────────────────                                                       │
│                                                                                  │
│  filter {                                                                        │
│    # Add processing timestamp                                                   │
│    mutate {                                                                      │
│      add_field => { "processed_at" => "%{@timestamp}" }                        │
│    }                                                                             │
│                                                                                  │
│    # Transform log level to uppercase (consistency)                             │
│    if [level] {                                                                  │
│      mutate { uppercase => ["level"] }                                          │
│    }                                                                             │
│                                                                                  │
│    # Convert types for proper ES indexing                                       │
│    if [price] {                                                                  │
│      mutate { convert => { "price" => "float" } }                              │
│    }                                                                             │
│    if [mileage] {                                                                │
│      mutate { convert => { "mileage" => "integer" } }                          │
│    }                                                                             │
│                                                                                  │
│    # Add cluster metadata                                                       │
│    mutate {                                                                      │
│      add_field => { "cluster" => "auto1-production" }                          │
│    }                                                                             │
│  }                                                                               │
│                                                                                  │
│  WHY these transforms?                                                          │
│  • Type conversion: "price": "35000" (string) → "price": 35000 (number)        │
│                     Without this, ES might index as text, breaking aggregations│
│  • Uppercase level: "info" and "INFO" become same, easier filtering           │
│  • Metadata: Know which cluster/pipeline processed this data                   │
│                                                                                  │
│  OUTPUT STAGE (Load)                                                            │
│  ───────────────────                                                            │
│                                                                                  │
│  output {                                                                        │
│    elasticsearch {                                                               │
│      hosts => ["http://elasticsearch.observability:9200"]                       │
│      index => "logs-%{+YYYY.MM.dd}"                                             │
│    }                                                                             │
│  }                                                                               │
│                                                                                  │
│  WHY date-based index?                                                          │
│  • Daily indices: logs-2024.01.15, logs-2024.01.16                             │
│  • Easy to delete old data: just delete logs-2024.01.* indices                 │
│  • ILM can manage lifecycle per index                                          │
│  • Queries on recent data only search relevant indices                         │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "Walk me through your Logstash pipeline."

**Your Answer:**
> "Our pipeline has three stages:
> 
> **Input**: Consumes from Kafka topics using a consumer group. This lets us scale Logstash horizontally - multiple instances share the partitions.
> 
> **Filter**: This is where ETL happens. We:
> - Parse JSON (codec handles this)
> - Convert types - price from string to float for aggregations
> - Normalize data - uppercase log levels for consistency
> - Add metadata - cluster name, processing timestamp for debugging
> 
> **Output**: Write to Elasticsearch with date-based indices. logs-2024.01.15 pattern makes lifecycle management easy - ILM policies can age out old indices, and we can quickly find or delete data from specific dates."

---

# PART 4: JENKINS - CI/CD FOR INFRASTRUCTURE

## Why Jenkins for ES Operations?

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                    JENKINS FOR ELASTICSEARCH OPERATIONS                          │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  WHY NOT JUST RUN COMMANDS MANUALLY?                                            │
│                                                                                  │
│  Manual Process (Bad):                                                          │
│  1. SSH to server                                                               │
│  2. Remember the commands                                                        │
│  3. Run them in order                                                           │
│  4. Hope you didn't forget a step                                               │
│  5. No audit trail                                                               │
│  6. Different person might do it differently                                     │
│                                                                                  │
│  Jenkins Pipeline (Good):                                                        │
│  1. Click "Build" (or triggered automatically)                                  │
│  2. Pipeline runs exact same steps every time                                   │
│  3. Full audit log of who ran what when                                         │
│  4. Can require approval for production                                         │
│  5. Notifications on success/failure                                             │
│                                                                                  │
│                                                                                  │
│  EXAMPLE: ES Rolling Restart Pipeline                                           │
│  ─────────────────────────────────────                                          │
│                                                                                  │
│  pipeline {                                                                       │
│    agent any                                                                      │
│                                                                                  │
│    parameters {                                                                   │
│      booleanParam(name: 'DRY_RUN', defaultValue: true)                         │
│    }                                                                             │
│                                                                                  │
│    stages {                                                                       │
│      stage('Pre-flight Check') {                                                │
│        steps {                                                                   │
│          script {                                                                │
│            def health = sh(script: '''                                          │
│              curl -s http://elasticsearch:9200/_cluster/health |               │
│              jq -r '.status'                                                    │
│            ''', returnStdout: true).trim()                                      │
│                                                                                  │
│            if (health != 'green') {                                             │
│              error("Cluster must be GREEN. Current: ${health}")                │
│            }                                                                     │
│          }                                                                       │
│        }                                                                         │
│      }                                                                           │
│                                                                                  │
│      stage('Disable Shard Allocation') {                                        │
│        when { expression { !params.DRY_RUN } }                                  │
│        steps {                                                                   │
│          sh '''                                                                  │
│            curl -X PUT "http://elasticsearch:9200/_cluster/settings" \          │
│              -H "Content-Type: application/json" \                              │
│              -d '{"persistent":{                                                │
│                "cluster.routing.allocation.enable":"primaries"                  │
│              }}'                                                                 │
│          '''                                                                     │
│        }                                                                         │
│      }                                                                           │
│                                                                                  │
│      stage('Rolling Restart') {                                                 │
│        when { expression { !params.DRY_RUN } }                                  │
│        steps {                                                                   │
│          script {                                                                │
│            def nodes = ['elasticsearch-2', 'elasticsearch-1', 'elasticsearch-0']│
│            for (node in nodes) {                                                │
│              sh "kubectl rollout restart statefulset/elasticsearch"             │
│              sh "kubectl rollout status statefulset/elasticsearch"              │
│              sleep(60)  // Wait for stabilization                               │
│            }                                                                     │
│          }                                                                       │
│        }                                                                         │
│      }                                                                           │
│                                                                                  │
│      stage('Re-enable Allocation') {                                            │
│        when { expression { !params.DRY_RUN } }                                  │
│        steps {                                                                   │
│          sh '''                                                                  │
│            curl -X PUT "http://elasticsearch:9200/_cluster/settings" \          │
│              -H "Content-Type: application/json" \                              │
│              -d '{"persistent":{                                                │
│                "cluster.routing.allocation.enable":"all"                        │
│              }}'                                                                 │
│          '''                                                                     │
│        }                                                                         │
│      }                                                                           │
│                                                                                  │
│      stage('Verify Green') {                                                    │
│        steps {                                                                   │
│          sh '''                                                                  │
│            for i in {1..30}; do                                                 │
│              status=$(curl -s http://elasticsearch:9200/_cluster/health |       │
│                       jq -r '.status')                                          │
│              if [ "$status" = "green" ]; then                                   │
│                echo "Cluster is GREEN"                                          │
│                exit 0                                                            │
│              fi                                                                  │
│              sleep 10                                                            │
│            done                                                                  │
│            echo "Cluster did not return to GREEN"                               │
│            exit 1                                                                │
│          '''                                                                     │
│        }                                                                         │
│      }                                                                           │
│    }                                                                             │
│                                                                                  │
│    post {                                                                        │
│      success { echo "✅ Rolling restart completed successfully" }               │
│      failure { echo "❌ Rolling restart FAILED - investigate!" }                │
│    }                                                                             │
│  }                                                                               │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Interview Question:** "How do you automate Elasticsearch operations?"

**Your Answer:**
> "I use Jenkins pipelines for all ES operations. For example, our rolling restart pipeline:
> 
> 1. **Pre-flight check** - Verifies cluster is GREEN. Never start maintenance on a degraded cluster.
> 
> 2. **Disable shard allocation** - Prevents ES from moving shards during the restart. Without this, ES would try to rebalance every time a node goes down, wasting resources.
> 
> 3. **Restart nodes** - One at a time, waiting for each to rejoin before continuing.
> 
> 4. **Re-enable allocation** - Allow shard rebalancing again.
> 
> 5. **Verify** - Wait for cluster to return to GREEN.
> 
> The pipeline has a DRY_RUN parameter - I always test first. All runs are logged in Jenkins for audit. For production, we require manual approval between stages."

---

# SUMMARY: How Everything Connects

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                    COMPLETE SYSTEM - HOW IT ALL FITS                             │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  INFRASTRUCTURE LAYER (Terraform)                                               │
│  ────────────────────────────────                                               │
│  Terraform provisions:                                                          │
│  └── VPC → where everything runs, network isolation                            │
│      └── EKS → Kubernetes cluster to run containers                            │
│          └── Node Group → EC2 instances that run pods                          │
│  └── S3 → ES snapshots storage                                                 │
│  └── DynamoDB → Terraform state locking                                        │
│  └── IAM → Permissions for everything                                           │
│                                                                                  │
│  State stored in S3 (versioned, encrypted, locked)                             │
│  Changes via: terraform plan → review → terraform apply                         │
│                                                                                  │
│                                                                                  │
│  PLATFORM LAYER (Kubernetes)                                                    │
│  ──────────────────────────────                                                 │
│  K8s manages:                                                                    │
│  └── Pods → running containers                                                  │
│  └── StatefulSets → ES with persistent storage                                 │
│  └── Deployments → stateless apps (Kibana, Logstash, Jenkins)                  │
│  └── Services → networking between pods                                         │
│  └── PVCs → storage attached to pods                                           │
│  └── ConfigMaps → configuration files                                           │
│                                                                                  │
│  Changes via: kubectl apply -f manifest.yaml                                    │
│  Self-healing: pod dies → K8s recreates it                                      │
│                                                                                  │
│                                                                                  │
│  DATA LAYER (ES + Kafka)                                                        │
│  ────────────────────────                                                       │
│  Data flows:                                                                     │
│  └── Apps generate logs/events                                                  │
│      └── → Kafka (buffer, decouple)                                            │
│          └── → Logstash (transform, enrich)                                    │
│              └── → Elasticsearch (index, search)                               │
│                  └── → Kibana (visualize, alert)                               │
│                                                                                  │
│  ES stores data on PVCs (EBS volumes)                                          │
│  Snapshots go to S3 (backup)                                                    │
│                                                                                  │
│                                                                                  │
│  OPERATIONS LAYER (Jenkins)                                                     │
│  ─────────────────────────                                                      │
│  Jenkins automates:                                                              │
│  └── ES rolling restarts                                                        │
│  └── ES snapshots                                                               │
│  └── Health checks                                                              │
│  └── Terraform apply (infrastructure changes)                                  │
│  └── Application deployments                                                    │
│                                                                                  │
│  Changes audited, can require approval, consistent execution                    │
│                                                                                  │
│                                                                                  │
│  MONITORING LAYER (Kibana)                                                      │
│  ─────────────────────────                                                      │
│  Kibana provides:                                                                │
│  └── Dashboards → visualize logs, metrics                                      │
│  └── Discover → search and explore data                                        │
│  └── Alerting → notify on issues                                               │
│  └── Dev Tools → ES query console                                              │
│                                                                                  │
└──────────────────────────────────────────────────────────────────────────────────┘
```

---

## Your Story for the Interview

When they ask "Tell me about your current infrastructure":

> "At Deltek, I manage Elasticsearch clusters for log aggregation and search. Let me walk you through the architecture:
>
> **Infrastructure**: We use Terraform for AWS provisioning - VPCs, EC2 instances, S3 for ES snapshots. State is stored in S3 with DynamoDB locking so our team can collaborate without conflicts. All changes go through Jenkins - terraform plan, review, then apply.
>
> **Data Pipeline**: Applications send logs to Kafka topics. This decouples our apps from ES - if ES needs maintenance, messages queue in Kafka, nothing is lost. Logstash consumes from Kafka, transforms the data - parsing JSON, converting types, adding metadata - then indexes to ES with date-based indices.
>
> **Elasticsearch**: I manage 10+ node clusters across environments. I've set up ILM policies for lifecycle management - hot phase for recent data, warm for older, delete after retention period. Snapshots go to S3 daily.
>
> **Operations**: All ES operations are Jenkins pipelines - rolling restarts, snapshot management, health checks. This ensures consistency and audit trails. We never run ad-hoc commands in production.
>
> **Monitoring**: Kibana dashboards show cluster health, ingestion rates, search latency. Alerting rules notify us on error spikes or cluster issues.
>
> This aligns well with what I see AUTO1 needs - same stack, similar scale, same operational challenges."
