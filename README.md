# AUTO1 Production Lab

[![Terraform](https://github.com/YOUR_USERNAME/auto1-lab/actions/workflows/terraform.yml/badge.svg)](https://github.com/YOUR_USERNAME/auto1-lab/actions/workflows/terraform.yml)
[![Kubernetes](https://github.com/YOUR_USERNAME/auto1-lab/actions/workflows/kubernetes.yml/badge.svg)](https://github.com/YOUR_USERNAME/auto1-lab/actions/workflows/kubernetes.yml)

Production simulation of **AUTO1 Group's** infrastructure - Europe's largest used car platform.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        AUTO1 PRODUCTION SIMULATION                          │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│   ┌──────────┐     ┌───────────┐     ┌──────────────┐     ┌──────────┐    │
│   │ Frontend │────▶│Search API │────▶│Elasticsearch │◀────│ Kibana   │    │
│   │ (React)  │     │ (Python)  │     │  (3 nodes)   │     │          │    │
│   └──────────┘     └─────┬─────┘     └──────▲───────┘     └──────────┘    │
│                          │                  │                              │
│                          │           ┌──────┴───────┐                      │
│                          │           │  Data Sync   │                      │
│                          │           │   Service    │                      │
│                          │           └──────▲───────┘                      │
│                          │                  │                              │
│                          ▼                  │                              │
│                     ┌────────┐       ┌──────┴───────┐                      │
│                     │ Kafka  │       │  PostgreSQL  │                      │
│                     │        │       │ (Source of   │                      │
│                     └────┬───┘       │   Truth)     │                      │
│                          │           └──────────────┘                      │
│                          ▼                                                 │
│                     ┌────────┐                                             │
│                     │Logstash│──────▶ ES (logs-*, searches-*)             │
│                     │ (ETL)  │                                             │
│                     └────────┘                                             │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

## 🚀 Quick Start

### Local (Docker Compose)

```bash
cd docker
./start.sh

# Access
http://localhost:3000   # AutoHero Frontend
http://localhost:5601   # Kibana
http://localhost:8080   # Search API
```

### AWS (Terraform + EKS)

```bash
# 1. Deploy infrastructure
cd terraform
terraform init
terraform apply

# 2. Deploy services
aws eks update-kubeconfig --name auto1-lab --region us-east-1
kubectl apply -f kubernetes/all-services.yaml
```

## 📦 Components

| Service | Technology | Purpose |
|---------|------------|---------|
| **Frontend** | React/HTML | AutoHero vehicle search UI |
| **Search API** | Python/Flask | Vehicle search backend |
| **PostgreSQL** | PostgreSQL 15 | Source of truth for vehicle data |
| **Elasticsearch** | ES 8.11 (3 nodes) | Search engine |
| **Kafka** | Confluent 7.5 | Event streaming |
| **Logstash** | Logstash 8.11 | ETL pipeline |
| **Kibana** | Kibana 8.11 | Monitoring & dashboards |
| **Jenkins** | Jenkins LTS | CI/CD pipelines |

## 🔄 Data Flow

### Vehicle Data (CQRS Pattern)
```
Dealer → PostgreSQL (writes) → Data Sync → Elasticsearch (reads)
```

### Event Pipeline
```
App Events → Kafka → Logstash (ETL) → Elasticsearch (analytics)
```

## 📁 Repository Structure

```
├── terraform/           # AWS infrastructure (VPC, EKS, S3, IAM)
│   ├── main.tf
│   └── bootstrap/       # S3 state backend
├── kubernetes/          # K8s manifests
│   └── all-services.yaml
├── docker/              # Local development
│   ├── docker-compose.yml
│   ├── postgres/        # DB schema & seed data
│   ├── logstash/        # ETL pipeline config
│   └── apps/            # Application code
├── docs/                # Documentation
│   ├── MASTER_WALKTHROUGH.md
│   └── TECHNICAL_WALKTHROUGH.md
└── .github/workflows/   # CI/CD pipelines
```

## 🔒 CI/CD Pipeline

1. **KICS Security Scan** - Terraform security scanning (blocks HIGH severity)
2. **Terraform Plan** - Auto-runs on PR, shows diff in comments
3. **Terraform Apply** - Manual approval required for production
4. **Kubernetes Deploy** - Validates and deploys manifests

## 📊 Monitoring

Access Kibana at `http://localhost:5601` (local) or via LoadBalancer (AWS)

- **Cluster Health**: Dev Tools → `GET _cluster/health`
- **Search Analytics**: Discover → `searches-*` index
- **Application Logs**: Discover → `logs-*` index

## 🛠️ Admin Scripts

```bash
# Elasticsearch
./docker/es-admin.sh health
./docker/es-admin.sh indices
./docker/es-admin.sh nodes

# Kafka
./docker/kafka-admin.sh topics
./docker/kafka-admin.sh lag
./docker/kafka-admin.sh consume search-events 10
```

## 📚 Documentation

- [Master Walkthrough](docs/MASTER_WALKTHROUGH.md) - Complete guide
- [Technical Deep Dive](docs/TECHNICAL_WALKTHROUGH.md) - WHY behind every decision
- [Architecture](docs/ARCHITECTURE.md) - Visual diagrams
- [GitHub Setup](docs/GITHUB_SETUP.md) - CI/CD configuration

## 🎯 Interview Prep

This lab simulates AUTO1's production environment for Senior DevOps Engineer interviews:

- ✅ Elasticsearch cluster management (5+ nodes)
- ✅ Kafka + Logstash data pipelines
- ✅ Terraform infrastructure as code
- ✅ Kubernetes orchestration
- ✅ PostgreSQL database administration
- ✅ Jenkins CI/CD pipelines
- ✅ GitOps workflow with KICS scanning

## 📄 License

MIT - Built for learning and interview preparation.
