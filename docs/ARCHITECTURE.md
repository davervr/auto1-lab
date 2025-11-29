# AUTO1 Production Lab Architecture
## Complete AWS + Kubernetes Simulation

---

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                              AWS CLOUD                                                   │
│                                            (us-east-1)                                                   │
│                                                                                                          │
│  ┌────────────────────────────────────────────────────────────────────────────────────────────────────┐ │
│  │                                              VPC                                                    │ │
│  │                                         (10.0.0.0/16)                                               │ │
│  │                                                                                                     │ │
│  │  ┌──────────────────────────────────────────────────────────────────────────────────────────────┐  │ │
│  │  │                                    PUBLIC SUBNETS                                             │  │ │
│  │  │                              (10.0.1.0/24, 10.0.2.0/24)                                       │  │ │
│  │  │                                                                                               │  │ │
│  │  │    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐                  │  │ │
│  │  │    │   Internet  │    │     NAT     │    │  Kibana     │    │  Jenkins    │                  │  │ │
│  │  │    │   Gateway   │    │   Gateway   │    │    ALB      │    │    ALB      │                  │  │ │
│  │  │    │             │    │             │    │  :5601      │    │   :8080     │                  │  │ │
│  │  │    └──────┬──────┘    └──────┬──────┘    └──────┬──────┘    └──────┬──────┘                  │  │ │
│  │  │           │                  │                  │                  │                          │  │ │
│  │  └───────────┼──────────────────┼──────────────────┼──────────────────┼──────────────────────────┘  │ │
│  │              │                  │                  │                  │                             │ │
│  │              │                  │                  │                  │                             │ │
│  │  ┌───────────┼──────────────────┼──────────────────┼──────────────────┼──────────────────────────┐  │ │
│  │  │           │                  │                  │                  │                          │  │ │
│  │  │           │           PRIVATE SUBNETS (10.0.10.0/24, 10.0.11.0/24)                            │  │ │
│  │  │           │                  │                  │                  │                          │  │ │
│  │  │           │                  │                  ▼                  ▼                          │  │ │
│  │  │  ┌────────┴──────────────────┴─────────────────────────────────────────────────────────────┐ │  │ │
│  │  │  │                                                                                          │ │  │ │
│  │  │  │                                   EKS CLUSTER                                            │ │  │ │
│  │  │  │                                  (auto1-lab)                                             │ │  │ │
│  │  │  │                                                                                          │ │  │ │
│  │  │  │  ┌──────────────────────────────────────────────────────────────────────────────────┐   │ │  │ │
│  │  │  │  │                           WORKER NODE 1 (t3.xlarge)                               │   │ │  │ │
│  │  │  │  │                            4 vCPU, 16GB RAM                                       │   │ │  │ │
│  │  │  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │   │ │  │ │
│  │  │  │  │  │elasticsearch│  │   kibana    │  │  logstash   │  │   jenkins   │              │   │ │  │ │
│  │  │  │  │  │     -0      │  │             │  │             │  │             │              │   │ │  │ │
│  │  │  │  │  │  (master+   │  │ (Dashboard) │  │   (ETL)     │  │  (CI/CD)    │              │   │ │  │ │
│  │  │  │  │  │   data)     │  │             │  │             │  │             │              │   │ │  │ │
│  │  │  │  │  └─────────────┘  └─────────────┘  └─────────────┘  └─────────────┘              │   │ │  │ │
│  │  │  │  └──────────────────────────────────────────────────────────────────────────────────┘   │ │  │ │
│  │  │  │                                                                                          │ │  │ │
│  │  │  │  ┌──────────────────────────────────────────────────────────────────────────────────┐   │ │  │ │
│  │  │  │  │                           WORKER NODE 2 (t3.xlarge)                               │   │ │  │ │
│  │  │  │  │                            4 vCPU, 16GB RAM                                       │   │ │  │ │
│  │  │  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐                               │   │ │  │ │
│  │  │  │  │  │elasticsearch│  │    kafka    │  │  zookeeper  │                               │   │ │  │ │
│  │  │  │  │  │     -1      │  │             │  │             │                               │   │ │  │ │
│  │  │  │  │  │  (master+   │  │  (Message   │  │  (Kafka     │                               │   │ │  │ │
│  │  │  │  │  │   data)     │  │   Queue)    │  │   Coord)    │                               │   │ │  │ │
│  │  │  │  │  └─────────────┘  └─────────────┘  └─────────────┘                               │   │ │  │ │
│  │  │  │  └──────────────────────────────────────────────────────────────────────────────────┘   │ │  │ │
│  │  │  │                                                                                          │ │  │ │
│  │  │  │  ┌──────────────────────────────────────────────────────────────────────────────────┐   │ │  │ │
│  │  │  │  │                           WORKER NODE 3 (t3.xlarge)                               │   │ │  │ │
│  │  │  │  │                            4 vCPU, 16GB RAM                                       │   │ │  │ │
│  │  │  │  │  ┌─────────────┐  ┌─────────────┐                                                │   │ │  │ │
│  │  │  │  │  │elasticsearch│  │    log      │                                                │   │ │  │ │
│  │  │  │  │  │     -2      │  │  generator  │                                                │   │ │  │ │
│  │  │  │  │  │  (master+   │  │  (Python)   │                                                │   │ │  │ │
│  │  │  │  │  │   data)     │  │             │                                                │   │ │  │ │
│  │  │  │  │  └─────────────┘  └─────────────┘                                                │   │ │  │ │
│  │  │  │  └──────────────────────────────────────────────────────────────────────────────────┘   │ │  │ │
│  │  │  │                                                                                          │ │  │ │
│  │  │  └──────────────────────────────────────────────────────────────────────────────────────────┘ │  │ │
│  │  │                                                                                               │  │ │
│  │  └───────────────────────────────────────────────────────────────────────────────────────────────┘  │ │
│  │                                                                                                     │ │
│  └─────────────────────────────────────────────────────────────────────────────────────────────────────┘ │
│                                                                                                          │
│  ┌─────────────────────────────────────────────────────────────────────────────────────────────────────┐ │
│  │                                           S3 BUCKETS                                                │ │
│  │                                                                                                     │ │
│  │   ┌───────────────────────────────┐       ┌───────────────────────────────┐                        │ │
│  │   │  auto1-lab-terraform-state-*  │       │   auto1-lab-es-snapshots-*    │                        │ │
│  │   │                               │       │                               │                        │ │
│  │   │  • Terraform state file       │       │  • ES daily snapshots         │                        │ │
│  │   │  • Versioning enabled         │       │  • 30-day retention           │                        │ │
│  │   │  • Encryption: AES256         │       │  • Versioning enabled         │                        │ │
│  │   └───────────────────────────────┘       └───────────────────────────────┘                        │ │
│  │                                                                                                     │ │
│  └─────────────────────────────────────────────────────────────────────────────────────────────────────┘ │
│                                                                                                          │
│  ┌─────────────────────────────────────────────────────────────────────────────────────────────────────┐ │
│  │                                         DYNAMODB TABLE                                              │ │
│  │                                                                                                     │ │
│  │   ┌───────────────────────────────┐                                                                │ │
│  │   │  auto1-lab-terraform-locks    │  ← Terraform state locking (prevents concurrent apply)         │ │
│  │   └───────────────────────────────┘                                                                │ │
│  │                                                                                                     │ │
│  └─────────────────────────────────────────────────────────────────────────────────────────────────────┘ │
│                                                                                                          │
└──────────────────────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Kubernetes Namespace Structure

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                              KUBERNETES NAMESPACES                                       │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                         │
│  NAMESPACE: observability                                                               │
│  ─────────────────────────                                                              │
│  ├── elasticsearch (StatefulSet, 3 replicas)                                           │
│  │   ├── elasticsearch-0  ──┐                                                          │
│  │   ├── elasticsearch-1  ──┼── Persistent Volumes (20GB each, gp2)                   │
│  │   └── elasticsearch-2  ──┘                                                          │
│  │                                                                                      │
│  ├── kibana (Deployment, 1 replica)                                                    │
│  │   └── Service: LoadBalancer → AWS ALB → Public Access                              │
│  │                                                                                      │
│  └── logstash (Deployment, 1 replica)                                                  │
│      └── ConfigMap: Pipeline configuration (Kafka → ES)                               │
│                                                                                         │
│                                                                                         │
│  NAMESPACE: data-streaming                                                              │
│  ─────────────────────────                                                              │
│  ├── kafka (Deployment, 1 replica)                                                     │
│  │   └── Topics: app-logs, vehicle-events                                              │
│  │                                                                                      │
│  └── zookeeper (Deployment, 1 replica)                                                 │
│      └── Kafka coordination                                                            │
│                                                                                         │
│                                                                                         │
│  NAMESPACE: apps                                                                        │
│  ────────────────                                                                       │
│  └── log-generator (Deployment, 1 replica)                                             │
│      └── Python script generating logs + vehicle events → Kafka                        │
│                                                                                         │
│                                                                                         │
│  NAMESPACE: ci-cd                                                                       │
│  ────────────────                                                                       │
│  └── jenkins (Deployment, 1 replica)                                                   │
│      ├── PersistentVolumeClaim (10GB)                                                  │
│      └── Service: LoadBalancer → AWS ALB → Public Access                              │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Data Flow Architecture

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                                    DATA FLOW                                             │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                         │
│                                                                                         │
│   ┌─────────────────┐                                                                  │
│   │  Log Generator  │  (Python app in K8s)                                             │
│   │                 │                                                                   │
│   │  Generates:     │                                                                   │
│   │  • App logs     │                                                                   │
│   │  • Vehicle      │                                                                   │
│   │    events       │                                                                   │
│   └────────┬────────┘                                                                  │
│            │                                                                            │
│            │  Produces to Kafka                                                         │
│            ▼                                                                            │
│   ┌─────────────────────────────────────────────────────────────────────────────────┐  │
│   │                                    KAFKA                                         │  │
│   │                                                                                  │  │
│   │   Topics:                                                                        │  │
│   │   ┌─────────────────┐    ┌─────────────────┐                                    │  │
│   │   │    app-logs     │    │  vehicle-events │                                    │  │
│   │   │                 │    │                 │                                    │  │
│   │   │  {              │    │  {              │                                    │  │
│   │   │    level: INFO, │    │    event: sold, │                                    │  │
│   │   │    service: x,  │    │    make: BMW,   │                                    │  │
│   │   │    message: ... │    │    price: 35000 │                                    │  │
│   │   │  }              │    │  }              │                                    │  │
│   │   └─────────────────┘    └─────────────────┘                                    │  │
│   │                                                                                  │  │
│   └─────────────────────────────────┬────────────────────────────────────────────────┘  │
│                                     │                                                   │
│                                     │  Consumer Group: logstash-consumer                │
│                                     ▼                                                   │
│   ┌─────────────────────────────────────────────────────────────────────────────────┐  │
│   │                                  LOGSTASH                                        │  │
│   │                               (ETL Pipeline)                                     │  │
│   │                                                                                  │  │
│   │   Input:   Kafka (app-logs, vehicle-events)                                     │  │
│   │                                                                                  │  │
│   │   Filter:  • Add timestamp                                                      │  │
│   │            • Uppercase level                                                    │  │
│   │            • Convert types (price→float, mileage→int)                          │  │
│   │            • Add cluster metadata                                               │  │
│   │                                                                                  │  │
│   │   Output:  Elasticsearch (logs-YYYY.MM.dd index)                               │  │
│   │                                                                                  │  │
│   └─────────────────────────────────┬────────────────────────────────────────────────┘  │
│                                     │                                                   │
│                                     │  Bulk indexing                                    │
│                                     ▼                                                   │
│   ┌─────────────────────────────────────────────────────────────────────────────────┐  │
│   │                              ELASTICSEARCH                                       │  │
│   │                            (3-node cluster)                                      │  │
│   │                                                                                  │  │
│   │   ┌─────────────┐    ┌─────────────┐    ┌─────────────┐                        │  │
│   │   │    es-0     │    │    es-1     │    │    es-2     │                        │  │
│   │   │   master    │    │   master    │    │   master    │                        │  │
│   │   │   + data    │    │   + data    │    │   + data    │                        │  │
│   │   └─────────────┘    └─────────────┘    └─────────────┘                        │  │
│   │                                                                                  │  │
│   │   Indices:                                                                       │  │
│   │   ├── logs-2024.01.15  (application logs)                                       │  │
│   │   ├── logs-2024.01.16                                                           │  │
│   │   └── ...                                                                        │  │
│   │                                                                                  │  │
│   │   Snapshots → S3 Bucket                                                         │  │
│   │                                                                                  │  │
│   └─────────────────────────────────┬────────────────────────────────────────────────┘  │
│                                     │                                                   │
│                                     │  Query                                            │
│                                     ▼                                                   │
│   ┌─────────────────────────────────────────────────────────────────────────────────┐  │
│   │                                 KIBANA                                           │  │
│   │                                                                                  │  │
│   │   • Dashboards (log volume, error rates, services)                              │  │
│   │   • Discover (search logs)                                                       │  │
│   │   • Alerting (error rate > threshold → notification)                            │  │
│   │   • Dev Tools (ES query console)                                                │  │
│   │                                                                                  │  │
│   │   Access: http://<ALB-DNS>:5601                                                 │  │
│   │                                                                                  │  │
│   └──────────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Terraform Resources Created

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                              TERRAFORM RESOURCES                                         │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                         │
│  BOOTSTRAP (terraform/bootstrap/)                                                       │
│  ─────────────────────────────────                                                      │
│  ├── aws_s3_bucket.terraform_state         # State storage                             │
│  ├── aws_s3_bucket_versioning              # State history                             │
│  ├── aws_s3_bucket_encryption              # AES256 encryption                         │
│  ├── aws_s3_bucket_public_access_block     # Security                                  │
│  └── aws_dynamodb_table.terraform_locks    # State locking                             │
│                                                                                         │
│  MAIN INFRASTRUCTURE (terraform/main.tf)                                               │
│  ────────────────────────────────────────                                              │
│                                                                                         │
│  VPC:                                                                                   │
│  ├── aws_vpc.main                          # 10.0.0.0/16                               │
│  ├── aws_internet_gateway.main             # Internet access                           │
│  ├── aws_subnet.public[0,1]                # 10.0.1.0/24, 10.0.2.0/24                 │
│  ├── aws_subnet.private[0,1]               # 10.0.10.0/24, 10.0.11.0/24               │
│  ├── aws_eip.nat                           # NAT Gateway IP                            │
│  ├── aws_nat_gateway.main                  # Outbound for private subnets              │
│  ├── aws_route_table.public                # IGW route                                 │
│  ├── aws_route_table.private               # NAT route                                 │
│  └── aws_route_table_association.*         # Subnet associations                       │
│                                                                                         │
│  EKS:                                                                                   │
│  ├── aws_eks_cluster.main                  # Kubernetes control plane                  │
│  ├── aws_eks_node_group.main               # 3x t3.xlarge workers                      │
│  ├── aws_iam_role.eks_cluster              # Cluster IAM role                          │
│  ├── aws_iam_role.eks_nodes                # Node IAM role                             │
│  ├── aws_iam_role_policy_attachment.*      # EKS policies                              │
│  └── aws_iam_role_policy.eks_s3_access     # S3 access for ES snapshots               │
│                                                                                         │
│  S3:                                                                                    │
│  ├── aws_s3_bucket.es_snapshots            # ES backup storage                         │
│  ├── aws_s3_bucket_versioning              # Snapshot versioning                       │
│  └── aws_s3_bucket_lifecycle_configuration # 30-day expiration                        │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Component Versions

| Component | Version | Notes |
|-----------|---------|-------|
| Kubernetes (EKS) | 1.28 | Current stable |
| Elasticsearch | 8.11.0 | Latest 8.x |
| Kibana | 8.11.0 | Matches ES |
| Logstash | 8.11.0 | Matches ES |
| Kafka | 7.5.0 (Confluent) | Stable |
| Jenkins | LTS | Latest LTS |
| Terraform | >= 1.0 | AWS provider ~5.0 |

---

## Port Mapping

| Service | Internal Port | External Access |
|---------|---------------|-----------------|
| Elasticsearch | 9200, 9300 | ClusterIP (internal only) |
| Kibana | 5601 | LoadBalancer (public ALB) |
| Kafka | 9092 | ClusterIP (internal only) |
| Jenkins | 8080 | LoadBalancer (public ALB) |

---

## Interview Summary

This architecture demonstrates:

| Skill | How It's Shown |
|-------|----------------|
| **AWS Expert** | VPC, EKS, S3, IAM, NAT Gateway, ALB |
| **Kubernetes** | StatefulSet, Deployments, Services, PVC, ConfigMaps |
| **Terraform** | Complete IaC, S3 backend, modular structure |
| **Elasticsearch** | 3-node cluster, production-like setup |
| **Data Pipeline** | Kafka → Logstash → ES (full ETL) |
| **CI/CD** | Jenkins on K8s |
| **Observability** | Kibana dashboards & alerting |
