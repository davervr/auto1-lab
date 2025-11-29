# AUTO1 Lab - GitHub Repository Structure
## How AUTO1 Organizes 100+ Terraform Repos

---

## Repository Structure (What AUTO1 Likely Uses)

```
github.com/auto1-group/
│
├── infrastructure/
│   ├── terraform-aws-vpc/           # Reusable VPC module
│   ├── terraform-aws-eks/           # Reusable EKS module
│   ├── terraform-aws-rds/           # Reusable RDS module
│   ├── terraform-aws-s3/            # Reusable S3 module
│   ├── terraform-aws-elasticsearch/ # ES infrastructure
│   └── terraform-modules/           # Shared modules
│
├── platform/
│   ├── eks-clusters/                # EKS cluster definitions
│   ├── kafka-clusters/              # Kafka infrastructure
│   ├── elasticsearch-clusters/      # ES cluster configs
│   └── observability/               # Monitoring stack
│
├── applications/
│   ├── vehicle-search-api/          # Search service
│   ├── vehicle-inventory-api/       # Inventory service
│   ├── pricing-service/             # Pricing logic
│   └── ... (800+ microservices)
│
├── data/
│   ├── data-pipelines/              # ETL/Logstash configs
│   ├── kafka-topics/                # Topic definitions
│   └── elasticsearch-indices/       # Index templates, ILM
│
└── ops/
    ├── jenkins-pipelines/           # CI/CD definitions
    ├── alerting-rules/              # Kibana/Prometheus alerts
    └── runbooks/                    # Operational procedures
```

---

## Your Lab - GitHub Repos to Create

### Option 1: Single Mono-Repo (Simpler for Interview)

```
github.com/YOUR_USERNAME/auto1-lab/
├── terraform/
│   ├── modules/
│   │   ├── vpc/
│   │   ├── eks/
│   │   └── elasticsearch/
│   ├── environments/
│   │   ├── dev/
│   │   ├── staging/
│   │   └── prod/
│   └── bootstrap/
├── kubernetes/
│   ├── base/
│   └── overlays/
├── docker/
├── docs/
└── .github/
    └── workflows/
```

### Option 2: Multiple Repos (More Realistic)

```
github.com/YOUR_USERNAME/
├── auto1-terraform-infra/      # VPC, EKS, RDS
├── auto1-terraform-data/       # ES, Kafka, Logstash
├── auto1-k8s-manifests/        # Kubernetes configs
├── auto1-search-api/           # Application code
└── auto1-docs/                 # Documentation
```

---

## Setting Up GitHub Repos

### Step 1: Create Main Repository

```bash
# On your local machine
cd auto1-production

# Initialize git
git init
git add .
git commit -m "Initial commit: AUTO1 production simulation"

# Create repo on GitHub (via CLI or web)
gh repo create auto1-lab --public --source=. --remote=origin --push

# Or manually:
git remote add origin https://github.com/YOUR_USERNAME/auto1-lab.git
git branch -M main
git push -u origin main
```

### Step 2: Add GitHub Actions CI/CD

Create `.github/workflows/terraform.yml`:

```yaml
name: Terraform CI/CD

on:
  push:
    branches: [main]
    paths:
      - 'terraform/**'
  pull_request:
    branches: [main]
    paths:
      - 'terraform/**'

env:
  TF_VERSION: '1.6.0'
  AWS_REGION: 'us-east-1'

jobs:
  # ═══════════════════════════════════════════════════════════
  # SECURITY SCAN - KICS (like AUTO1 uses)
  # ═══════════════════════════════════════════════════════════
  security-scan:
    name: KICS Security Scan
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Run KICS Scan
        uses: checkmarx/kics-github-action@v1.7.0
        with:
          path: 'terraform'
          fail_on: high
          output_path: kics-results/
      
      - name: Upload KICS Results
        uses: actions/upload-artifact@v3
        if: always()
        with:
          name: kics-results
          path: kics-results/

  # ═══════════════════════════════════════════════════════════
  # TERRAFORM PLAN
  # ═══════════════════════════════════════════════════════════
  terraform-plan:
    name: Terraform Plan
    runs-on: ubuntu-latest
    needs: security-scan
    steps:
      - uses: actions/checkout@v4
      
      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: ${{ env.TF_VERSION }}
      
      - name: Configure AWS Credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: ${{ env.AWS_REGION }}
      
      - name: Terraform Init
        working-directory: terraform
        run: terraform init
      
      - name: Terraform Format Check
        working-directory: terraform
        run: terraform fmt -check -recursive
      
      - name: Terraform Validate
        working-directory: terraform
        run: terraform validate
      
      - name: Terraform Plan
        working-directory: terraform
        run: terraform plan -out=tfplan
      
      - name: Upload Plan
        uses: actions/upload-artifact@v3
        with:
          name: tfplan
          path: terraform/tfplan

  # ═══════════════════════════════════════════════════════════
  # TERRAFORM APPLY (main branch only, manual approval)
  # ═══════════════════════════════════════════════════════════
  terraform-apply:
    name: Terraform Apply
    runs-on: ubuntu-latest
    needs: terraform-plan
    if: github.ref == 'refs/heads/main' && github.event_name == 'push'
    environment: production  # Requires manual approval
    steps:
      - uses: actions/checkout@v4
      
      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: ${{ env.TF_VERSION }}
      
      - name: Configure AWS Credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: ${{ env.AWS_REGION }}
      
      - name: Download Plan
        uses: actions/download-artifact@v3
        with:
          name: tfplan
          path: terraform/
      
      - name: Terraform Init
        working-directory: terraform
        run: terraform init
      
      - name: Terraform Apply
        working-directory: terraform
        run: terraform apply -auto-approve tfplan
```

### Step 3: Add Kubernetes Deployment Workflow

Create `.github/workflows/kubernetes.yml`:

```yaml
name: Kubernetes Deployment

on:
  push:
    branches: [main]
    paths:
      - 'kubernetes/**'
  pull_request:
    branches: [main]
    paths:
      - 'kubernetes/**'

jobs:
  validate:
    name: Validate Manifests
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Setup kubectl
        uses: azure/setup-kubectl@v3
      
      - name: Validate YAML
        run: |
          kubectl apply --dry-run=client -f kubernetes/all-services.yaml
      
      - name: Kubeval Lint
        uses: instrumenta/kubeval-action@master
        with:
          files: kubernetes/

  deploy:
    name: Deploy to EKS
    runs-on: ubuntu-latest
    needs: validate
    if: github.ref == 'refs/heads/main'
    environment: production
    steps:
      - uses: actions/checkout@v4
      
      - name: Configure AWS Credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: us-east-1
      
      - name: Update kubeconfig
        run: aws eks update-kubeconfig --name auto1-lab --region us-east-1
      
      - name: Deploy to Kubernetes
        run: kubectl apply -f kubernetes/all-services.yaml
```

### Step 4: Add Docker Build Workflow

Create `.github/workflows/docker.yml`:

```yaml
name: Docker Build

on:
  push:
    branches: [main]
    paths:
      - 'docker/apps/**'
  pull_request:
    paths:
      - 'docker/apps/**'

jobs:
  build-search-api:
    name: Build Search API
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3
      
      - name: Login to DockerHub
        if: github.event_name == 'push'
        uses: docker/login-action@v3
        with:
          username: ${{ secrets.DOCKERHUB_USERNAME }}
          password: ${{ secrets.DOCKERHUB_TOKEN }}
      
      - name: Build and Push
        uses: docker/build-push-action@v5
        with:
          context: docker/apps/search-api
          push: ${{ github.event_name == 'push' }}
          tags: |
            ${{ secrets.DOCKERHUB_USERNAME }}/auto1-search-api:latest
            ${{ secrets.DOCKERHUB_USERNAME }}/auto1-search-api:${{ github.sha }}
```

---

## Repository Files to Add

### .gitignore

```gitignore
# Terraform
*.tfstate
*.tfstate.*
*.tfplan
.terraform/
.terraform.lock.hcl
crash.log
override.tf
override.tf.json
*_override.tf
*_override.tf.json

# Environment
.env
*.env
secrets/

# IDE
.idea/
.vscode/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Python
__pycache__/
*.py[cod]
venv/
.venv/

# Logs
*.log
logs/

# Docker
docker/apps/*/node_modules/
```

### README.md

```markdown
# AUTO1 Production Lab

Production simulation of AUTO1 Group's infrastructure:
- **Elasticsearch** cluster (3 nodes) for vehicle search
- **PostgreSQL** as source of truth for vehicle data
- **Kafka + Logstash** for event streaming and ETL
- **Terraform** for AWS infrastructure (EKS, VPC, S3)
- **Kubernetes** manifests for container orchestration

## Architecture

```
PostgreSQL → Data Sync → Elasticsearch ← Search API ← Frontend
                              ↑
Kafka → Logstash ─────────────┘
```

## Quick Start (Local Docker)

```bash
cd docker
./start.sh

# Access
http://localhost:3000  # Frontend
http://localhost:5601  # Kibana
```

## Deploy to AWS

```bash
cd terraform
terraform init
terraform apply
```

## CI/CD

- **KICS**: Security scanning on Terraform PRs
- **Terraform Plan**: Automatic on PR
- **Terraform Apply**: Manual approval required
- **Kubernetes**: Auto-deploy on merge to main

## Documentation

- [Master Walkthrough](docs/MASTER_WALKTHROUGH.md)
- [Technical Deep Dive](docs/TECHNICAL_WALKTHROUGH.md)
- [Architecture](docs/ARCHITECTURE.md)
```

---

## Interview Talking Point

> "I use GitHub for version control with a GitOps workflow:
>
> 1. **Infrastructure changes** go through PRs with KICS security scanning
> 2. **Terraform plan** runs automatically on every PR
> 3. **Apply requires manual approval** for production
> 4. **Kubernetes manifests** are validated with kubeval before deployment
>
> This matches what I saw in AUTO1's tech blog about their KICS integration - scanning Terraform on PRs and blocking HIGH severity issues. It's shift-left security."

---

## Commands to Set Up

```bash
# 1. Initialize repo
cd auto1-production
git init

# 2. Create .gitignore
cat > .gitignore << 'EOF'
*.tfstate
*.tfstate.*
.terraform/
.env
__pycache__/
*.log
EOF

# 3. Add GitHub workflows
mkdir -p .github/workflows
# (copy the workflow files above)

# 4. Commit and push
git add .
git commit -m "Initial commit: AUTO1 production simulation"
git remote add origin https://github.com/YOUR_USERNAME/auto1-lab.git
git push -u origin main

# 5. Set up GitHub Secrets (in GitHub web UI):
#    - AWS_ACCESS_KEY_ID
#    - AWS_SECRET_ACCESS_KEY
#    - DOCKERHUB_USERNAME
#    - DOCKERHUB_TOKEN
```
