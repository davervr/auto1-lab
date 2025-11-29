#!/bin/bash
# =============================================================================
# AUTO1 PRODUCTION LAB - AWS DEPLOYMENT
# =============================================================================
# Deploys full production simulation on AWS using:
# - Terraform (EKS, VPC, S3)
# - Kubernetes (ES, Kafka, Logstash, Kibana, Jenkins)
#
# For: A Cloud Guru AWS Sandbox (4 hours)
# =============================================================================

set -e

echo "=============================================="
echo "  AUTO1 Production Lab - AWS Deployment"
echo "=============================================="
echo ""

# -----------------------------------------------------------------------------
# Pre-flight Checks
# -----------------------------------------------------------------------------
echo "[Pre-flight] Checking required tools..."

command -v aws >/dev/null 2>&1 || { echo "AWS CLI required. Installing..."; curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" && unzip awscliv2.zip && sudo ./aws/install; }
command -v terraform >/dev/null 2>&1 || { echo "Terraform required. Installing..."; sudo yum install -y yum-utils && sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/AmazonLinux/hashicorp.repo && sudo yum -y install terraform; }
command -v kubectl >/dev/null 2>&1 || { echo "kubectl required. Installing..."; curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" && chmod +x kubectl && sudo mv kubectl /usr/local/bin/; }

echo "✅ All tools available"

# Check AWS credentials
echo ""
echo "[Pre-flight] Checking AWS credentials..."
aws sts get-caller-identity || { echo "❌ AWS credentials not configured. Run: aws configure"; exit 1; }
echo "✅ AWS credentials OK"

# -----------------------------------------------------------------------------
# PHASE 1: Terraform Infrastructure
# -----------------------------------------------------------------------------
echo ""
echo "=============================================="
echo "  PHASE 1: Creating AWS Infrastructure"
echo "=============================================="
echo ""
echo "This will create:"
echo "  - VPC with public/private subnets"
echo "  - EKS Cluster (takes ~15-20 minutes)"
echo "  - S3 bucket for ES snapshots"
echo "  - IAM roles"
echo ""
read -p "Continue? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 1
fi

cd ~/auto1-lab/terraform

echo ""
echo "[Terraform] Initializing..."
terraform init

echo ""
echo "[Terraform] Planning..."
terraform plan -out=tfplan

echo ""
echo "[Terraform] Applying (this takes 15-20 minutes)..."
START_TIME=$(date +%s)
terraform apply tfplan

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
echo ""
echo "✅ Infrastructure created in $((DURATION / 60)) minutes"

# Get outputs
CLUSTER_NAME=$(terraform output -raw cluster_name)
REGION=$(terraform output -raw region)
S3_BUCKET=$(terraform output -raw s3_bucket_name)

echo ""
echo "Cluster: $CLUSTER_NAME"
echo "Region: $REGION"
echo "S3 Bucket: $S3_BUCKET"

# -----------------------------------------------------------------------------
# PHASE 2: Configure kubectl
# -----------------------------------------------------------------------------
echo ""
echo "=============================================="
echo "  PHASE 2: Configuring kubectl"
echo "=============================================="

aws eks update-kubeconfig --region $REGION --name $CLUSTER_NAME

echo ""
echo "[kubectl] Verifying connection..."
kubectl get nodes

echo "✅ kubectl configured"

# -----------------------------------------------------------------------------
# PHASE 3: Deploy Kubernetes Services
# -----------------------------------------------------------------------------
echo ""
echo "=============================================="
echo "  PHASE 3: Deploying Services to Kubernetes"
echo "=============================================="

cd ~/auto1-lab/kubernetes

echo ""
echo "[K8s] Applying all manifests..."
kubectl apply -f all-services.yaml

echo ""
echo "[K8s] Waiting for services to start..."
echo "This may take 3-5 minutes for all pods to be ready."
echo ""

# Wait for ES to be ready
echo "Waiting for Elasticsearch..."
kubectl wait --for=condition=ready pod -l app=elasticsearch -n observability --timeout=300s || true

# Wait for Kibana
echo "Waiting for Kibana..."
kubectl wait --for=condition=ready pod -l app=kibana -n observability --timeout=180s || true

# Wait for Kafka
echo "Waiting for Kafka..."
kubectl wait --for=condition=ready pod -l app=kafka -n data-streaming --timeout=180s || true

echo ""
echo "[K8s] Checking pod status..."
kubectl get pods -A

# -----------------------------------------------------------------------------
# PHASE 4: Get Access URLs
# -----------------------------------------------------------------------------
echo ""
echo "=============================================="
echo "  PHASE 4: Getting Access URLs"
echo "=============================================="

echo ""
echo "Waiting for LoadBalancers to provision..."
sleep 30

KIBANA_URL=$(kubectl get svc kibana -n observability -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "pending")
JENKINS_URL=$(kubectl get svc jenkins -n ci-cd -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "pending")

echo ""
echo "=============================================="
echo "  LAB DEPLOYMENT COMPLETE!"
echo "=============================================="
echo ""
echo "  Access URLs:"
echo "  ─────────────────────────────────────────"
echo "  Kibana:  http://${KIBANA_URL}:5601"
echo "  Jenkins: http://${JENKINS_URL}:8080"
echo ""
echo "  ES Cluster (via kubectl):"
echo "  kubectl exec -n observability elasticsearch-0 -- curl -s localhost:9200/_cluster/health | jq"
echo ""
echo "  Kafka (via kubectl):"
echo "  kubectl exec -n data-streaming \$(kubectl get pod -n data-streaming -l app=kafka -o name) -- kafka-topics --bootstrap-server localhost:9092 --list"
echo ""
echo "  S3 Snapshot Bucket: $S3_BUCKET"
echo ""
echo "  Useful commands:"
echo "  ─────────────────────────────────────────"
echo "  kubectl get pods -A                    # All pods"
echo "  kubectl logs -n observability elasticsearch-0  # ES logs"
echo "  kubectl exec -it -n observability elasticsearch-0 -- bash  # Shell into ES"
echo ""
echo "=============================================="

# Save outputs
cat > ~/auto1-lab/lab-info.txt << EOF
AUTO1 Lab Information
=====================
Created: $(date)

Cluster: $CLUSTER_NAME
Region: $REGION
S3 Bucket: $S3_BUCKET

Kibana: http://${KIBANA_URL}:5601
Jenkins: http://${JENKINS_URL}:8080

kubectl configured: yes

Commands:
  kubectl get pods -A
  kubectl exec -n observability elasticsearch-0 -- curl -s localhost:9200/_cluster/health
EOF

echo ""
echo "Lab info saved to ~/auto1-lab/lab-info.txt"
