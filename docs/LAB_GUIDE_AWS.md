# AUTO1 Production Simulation Lab
## Full AWS + Kubernetes Environment

---

## What You're Building

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                              AWS CLOUD (us-east-1)                                       │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                         │
│  ┌─────────────────────────────────────────────────────────────────────────────────┐   │
│  │                                   VPC                                            │   │
│  │                                                                                  │   │
│  │   ┌─────────────────────────────────────────────────────────────────────────┐  │   │
│  │   │                         EKS CLUSTER                                      │  │   │
│  │   │                                                                          │  │   │
│  │   │  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐         │  │   │
│  │   │  │   Worker Node   │  │   Worker Node   │  │   Worker Node   │         │  │   │
│  │   │  │  (t3.xlarge)    │  │  (t3.xlarge)    │  │  (t3.xlarge)    │         │  │   │
│  │   │  │                 │  │                 │  │                 │         │  │   │
│  │   │  │  ES Pod (es-0)  │  │  ES Pod (es-1)  │  │  ES Pod (es-2)  │         │  │   │
│  │   │  │  Kibana Pod     │  │  Kafka Pod      │  │  Logstash Pod   │         │  │   │
│  │   │  │  Jenkins Pod    │  │  Zookeeper Pod  │  │  Generator Pod  │         │  │   │
│  │   │  └─────────────────┘  └─────────────────┘  └─────────────────┘         │  │   │
│  │   │                                                                          │  │   │
│  │   └──────────────────────────────────────────────────────────────────────────┘  │   │
│  │                                                                                  │   │
│  │   ┌──────────────┐    ┌──────────────┐                                         │   │
│  │   │  Public ALB  │    │  Public ALB  │                                         │   │
│  │   │   (Kibana)   │    │  (Jenkins)   │                                         │   │
│  │   └──────────────┘    └──────────────┘                                         │   │
│  │                                                                                  │   │
│  └──────────────────────────────────────────────────────────────────────────────────┘   │
│                                                                                         │
│  ┌──────────────────────┐                                                              │
│  │    S3 Bucket         │  ← ES Snapshots                                             │
│  │  (es-snapshots-xxx)  │                                                              │
│  └──────────────────────┘                                                              │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 4-Hour Lab Schedule

| Time | Phase | Activity |
|------|-------|----------|
| 0:00-0:05 | Setup | Start AWS Sandbox, open CloudShell |
| **0:05-0:25** | **Terraform** | Deploy VPC + EKS (~20 min) |
| **0:25-0:35** | **K8s Deploy** | Deploy all services |
| 0:35-0:45 | Verify | Check all pods running |
| **0:45-1:45** | **ES Admin** | ILM, mappings, troubleshooting |
| **1:45-2:15** | **Pipeline** | Kafka, Logstash operations |
| **2:15-2:45** | **Kibana** | Dashboards, alerting |
| **2:45-3:15** | **Jenkins** | CI/CD pipelines |
| 3:15-3:30 | Snapshots | S3 snapshot configuration |
| 3:30-3:45 | Review | Practice interview answers |
| 3:45-4:00 | Cleanup | (Sandbox auto-expires) |

---

# PHASE 1: AWS Deployment (30 min)

## Step 1.1: Start A Cloud Guru AWS Sandbox

1. Go to A Cloud Guru → **Playground** → **AWS Sandbox**
2. Click **Start Sandbox**
3. Note the credentials (Access Key, Secret Key, Region)
4. Click **Open Sandbox** → Opens AWS Console

## Step 1.2: Open CloudShell

In AWS Console:
1. Click the **CloudShell** icon (terminal icon in top nav)
2. Wait for it to initialize

## Step 1.3: Setup Lab Files

```bash
# Create lab directory
mkdir -p ~/auto1-lab/{terraform,kubernetes,scripts}
cd ~/auto1-lab

# Install terraform (if not present)
sudo yum install -y yum-utils
sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/AmazonLinux/hashicorp.repo
sudo yum -y install terraform

# Verify
terraform version
kubectl version --client
aws sts get-caller-identity
```

## Step 1.4: Create Terraform Files

Copy the Terraform code from `terraform/main.tf` into CloudShell:

```bash
cat > ~/auto1-lab/terraform/main.tf << 'EOF'
# [Paste the entire terraform/main.tf content here]
EOF
```

Or upload the files using CloudShell's "Actions" → "Upload file"

## Step 1.5: Deploy Infrastructure

### Option A: Quick Start (Local State)
For the 4-hour lab, you can use local state:

```bash
cd ~/auto1-lab/terraform

# Initialize
terraform init

# Plan
terraform plan

# Apply (takes ~15-20 minutes)
terraform apply -auto-approve
```

### Option B: Production Way (S3 Backend - Recommended)
This demonstrates proper Terraform practices:

```bash
# Step 1: Create S3 backend resources first
cd ~/auto1-lab/terraform/bootstrap
terraform init
terraform apply -auto-approve

# Note the bucket name from output

# Step 2: Update main.tf with backend config
cd ~/auto1-lab/terraform
# Edit main.tf - uncomment the backend "s3" block
# Replace ACCOUNT_ID with your actual account ID

# Step 3: Reinitialize with S3 backend
terraform init -migrate-state
# Type 'yes' to migrate state to S3

# Step 4: Apply
terraform apply -auto-approve
```

**Why S3 Backend?**
- State is stored remotely (team collaboration)
- Versioning (rollback if needed)
- Encryption (security)
- DynamoDB locking (prevents concurrent modifications)

**Interview phrase:**
> "We use S3 backend with DynamoDB locking for Terraform state. This enables team collaboration, provides state versioning for rollback, and prevents concurrent modifications that could corrupt state."

**While waiting (15-20 min):**
- Review the Kubernetes manifests
- Read through the ES administration exercises
- Prepare your interview answers

## Step 1.6: Configure kubectl

After Terraform completes:

```bash
# Get cluster name and region from terraform output
CLUSTER_NAME=$(terraform output -raw cluster_name)
REGION=$(terraform output -raw region)

# Configure kubectl
aws eks update-kubeconfig --region $REGION --name $CLUSTER_NAME

# Verify
kubectl get nodes
```

Expected output:
```
NAME                          STATUS   ROLES    AGE   VERSION
ip-10-0-10-xxx.ec2.internal   Ready    <none>   5m    v1.28.x
ip-10-0-11-xxx.ec2.internal   Ready    <none>   5m    v1.28.x
ip-10-0-10-xxx.ec2.internal   Ready    <none>   5m    v1.28.x
```

---

# PHASE 2: Deploy Kubernetes Services (10 min)

## Step 2.1: Create Kubernetes Manifests

```bash
cat > ~/auto1-lab/kubernetes/all-services.yaml << 'EOF'
# [Paste the entire kubernetes/all-services.yaml content here]
EOF
```

## Step 2.2: Deploy Everything

```bash
cd ~/auto1-lab/kubernetes

# Apply all manifests
kubectl apply -f all-services.yaml

# Watch pods come up
watch kubectl get pods -A
```

## Step 2.3: Wait for Services

```bash
# Wait for ES (most important)
kubectl wait --for=condition=ready pod -l app=elasticsearch -n observability --timeout=300s

# Check all pods
kubectl get pods -A
```

Expected output:
```
NAMESPACE        NAME                      READY   STATUS    
observability    elasticsearch-0           1/1     Running   
observability    elasticsearch-1           1/1     Running   
observability    elasticsearch-2           1/1     Running   
observability    kibana-xxx                1/1     Running   
observability    logstash-xxx              1/1     Running   
data-streaming   kafka-xxx                 1/1     Running   
data-streaming   zookeeper-xxx             1/1     Running   
apps             log-generator-xxx         1/1     Running   
ci-cd            jenkins-xxx               1/1     Running   
```

## Step 2.4: Get Access URLs

```bash
# Kibana URL
kubectl get svc kibana -n observability -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Jenkins URL
kubectl get svc jenkins -n ci-cd -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

---

# PHASE 3: Elasticsearch Administration (60 min)

## Exercise 3.1: Check Cluster Health

```bash
# Method 1: kubectl exec
kubectl exec -n observability elasticsearch-0 -- \
  curl -s localhost:9200/_cluster/health | jq

# Method 2: Port forward (for browser access)
kubectl port-forward -n observability svc/elasticsearch 9200:9200 &

# Then use curl locally
curl localhost:9200/_cluster/health?pretty
```

## Exercise 3.2: Explore the Cluster

```bash
# Alias for convenience
alias es="kubectl exec -n observability elasticsearch-0 -- curl -s"

# Cluster health
es localhost:9200/_cluster/health?pretty

# List nodes
es localhost:9200/_cat/nodes?v

# List indices
es localhost:9200/_cat/indices?v

# Shard distribution
es localhost:9200/_cat/shards?v
```

## Exercise 3.3: Create ILM Policy

```bash
kubectl exec -n observability elasticsearch-0 -- \
  curl -X PUT "localhost:9200/_ilm/policy/logs-policy" \
  -H "Content-Type: application/json" \
  -d '{
    "policy": {
      "phases": {
        "hot": {
          "min_age": "0ms",
          "actions": {
            "rollover": {
              "max_size": "50gb",
              "max_age": "7d"
            }
          }
        },
        "warm": {
          "min_age": "7d",
          "actions": {
            "shrink": {"number_of_shards": 1},
            "forcemerge": {"max_num_segments": 1}
          }
        },
        "delete": {
          "min_age": "90d",
          "actions": {"delete": {}}
        }
      }
    }
  }'

# Verify
kubectl exec -n observability elasticsearch-0 -- \
  curl -s localhost:9200/_ilm/policy/logs-policy | jq
```

## Exercise 3.4: Simulate Node Failure

```bash
# Step 1: Check current status
kubectl get pods -n observability -l app=elasticsearch

# Step 2: Delete a pod (simulates node failure)
kubectl delete pod elasticsearch-2 -n observability

# Step 3: Watch cluster status
watch 'kubectl exec -n observability elasticsearch-0 -- curl -s localhost:9200/_cluster/health | jq "{status, unassigned_shards}"'

# Step 4: Watch pod recovery
kubectl get pods -n observability -l app=elasticsearch -w

# Step 5: Kubernetes automatically recreates the pod
# StatefulSet ensures same identity (elasticsearch-2)
```

## Exercise 3.5: Rolling Restart

```bash
# Trigger rolling restart of ES StatefulSet
kubectl rollout restart statefulset elasticsearch -n observability

# Watch the rollout
kubectl rollout status statefulset elasticsearch -n observability

# Pods restart one at a time (OrderedReady)
```

## Exercise 3.6: Configure S3 Snapshot Repository

```bash
# Get S3 bucket name
S3_BUCKET=$(cd ~/auto1-lab/terraform && terraform output -raw s3_bucket_name)

# Register S3 repository (requires IAM permissions - already configured)
kubectl exec -n observability elasticsearch-0 -- \
  curl -X PUT "localhost:9200/_snapshot/s3_backup" \
  -H "Content-Type: application/json" \
  -d "{
    \"type\": \"s3\",
    \"settings\": {
      \"bucket\": \"$S3_BUCKET\",
      \"region\": \"us-east-1\"
    }
  }"

# Note: This may fail in sandbox due to IAM restrictions
# In production, this is how you'd configure it
```

---

# PHASE 4: Pipeline Operations (30 min)

## Exercise 4.1: Kafka Operations

```bash
# Get Kafka pod
KAFKA_POD=$(kubectl get pod -n data-streaming -l app=kafka -o name)

# List topics
kubectl exec -n data-streaming $KAFKA_POD -- \
  kafka-topics --bootstrap-server localhost:9092 --list

# Describe topic
kubectl exec -n data-streaming $KAFKA_POD -- \
  kafka-topics --bootstrap-server localhost:9092 --describe --topic app-logs

# Check consumer groups
kubectl exec -n data-streaming $KAFKA_POD -- \
  kafka-consumer-groups --bootstrap-server localhost:9092 --list

# Check consumer lag (CRITICAL!)
kubectl exec -n data-streaming $KAFKA_POD -- \
  kafka-consumer-groups --bootstrap-server localhost:9092 \
  --describe --group logstash-consumer
```

## Exercise 4.2: Logstash Monitoring

```bash
# Check Logstash logs
kubectl logs -n observability -l app=logstash --tail=50

# Check Logstash is receiving data
kubectl exec -n observability elasticsearch-0 -- \
  curl -s "localhost:9200/logs-*/_count" | jq
```

## Exercise 4.3: Verify Data Flow

```bash
# Check log generator is producing
kubectl logs -n apps -l app=log-generator --tail=20

# Check data in ES
kubectl exec -n observability elasticsearch-0 -- \
  curl -s "localhost:9200/logs-*/_search?size=5" | jq '.hits.hits[]._source'
```

---

# PHASE 5: Kibana (30 min)

## Exercise 5.1: Access Kibana

```bash
# Get Kibana URL
KIBANA_URL=$(kubectl get svc kibana -n observability -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "http://${KIBANA_URL}:5601"
```

Open in browser.

## Exercise 5.2: Create Index Pattern

1. Go to **Stack Management** → **Index Patterns**
2. Create pattern: `logs-*`
3. Select `@timestamp` as time field

## Exercise 5.3: Create Dashboard

1. Go to **Analytics** → **Dashboard**
2. Create visualizations:
   - Log count over time
   - Logs by level (pie chart)
   - Logs by service (bar chart)

## Exercise 5.4: Create Alert Rule

1. Go to **Stack Management** → **Rules and Connectors**
2. Create rule:
   - Name: "High Error Rate"
   - Type: Elasticsearch query
   - Index: `logs-*`
   - Query: `{"term": {"level": "ERROR"}}`
   - Threshold: > 10 in 5 minutes

---

# PHASE 6: Jenkins Pipelines (30 min)

## Exercise 6.1: Access Jenkins

```bash
# Get Jenkins URL
JENKINS_URL=$(kubectl get svc jenkins -n ci-cd -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "http://${JENKINS_URL}:8080"

# Get initial password
kubectl exec -n ci-cd $(kubectl get pod -n ci-cd -l app=jenkins -o name) -- \
  cat /var/jenkins_home/secrets/initialAdminPassword
```

## Exercise 6.2: Create ES Health Check Pipeline

Create pipeline with this script:

```groovy
pipeline {
    agent any
    
    stages {
        stage('Check ES Cluster') {
            steps {
                sh '''
                    # Note: In real env, use proper service discovery
                    curl -s http://elasticsearch.observability:9200/_cluster/health | jq
                '''
            }
        }
    }
}
```

---

# Key Interview Takeaways

After this lab, you can say:

| Topic | Your Experience |
|-------|-----------------|
| **AWS** | "Deployed EKS cluster with Terraform, configured VPC, S3 for snapshots, IAM roles" |
| **Kubernetes** | "Deployed ES as StatefulSet with persistent storage, managed rolling restarts" |
| **Elasticsearch** | "3-node cluster, ILM policies, node failure recovery, S3 snapshots" |
| **Terraform** | "Full infrastructure as code - VPC, EKS, S3, IAM in modular structure" |
| **Pipeline** | "Kafka → Logstash → ES pipeline, monitored consumer lag" |
| **CI/CD** | "Jenkins pipelines for ES operations on Kubernetes" |

---

# Cleanup

The A Cloud Guru sandbox auto-expires after 4 hours. No manual cleanup needed.

If you want to destroy early:
```bash
cd ~/auto1-lab/terraform
terraform destroy -auto-approve
```

---

**You now have REAL production experience with AUTO1's tech stack!** 🚀
