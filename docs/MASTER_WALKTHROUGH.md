# AUTO1 Complete Lab Walkthrough
## Everything You Need for the Technical Interview

---

# TABLE OF CONTENTS

1. [What You're Building](#1-what-youre-building)
2. [The Running Application](#2-the-running-application)
3. [Architecture Deep Dive](#3-architecture-deep-dive)
4. [PostgreSQL - Source of Truth](#4-postgresql---source-of-truth)
5. [Terraform Walkthrough](#5-terraform-walkthrough)
6. [Kubernetes Walkthrough](#6-kubernetes-walkthrough)
7. [Elasticsearch Walkthrough](#7-elasticsearch-walkthrough)
8. [Data Pipeline Walkthrough](#8-data-pipeline-walkthrough)
9. [Jenkins & Automation](#9-jenkins--automation)
10. [Interview Questions & Answers](#10-interview-questions--answers)
11. [Your Day-to-Day Story](#11-your-day-to-day-story)

---

# 1. WHAT YOU'RE BUILDING

## The AUTO1 Business

AUTO1 Group owns:
- **wirkaufendeinauto.de** - "We buy your car" (B2C purchasing)
- **AUTO1.com** - B2B dealer platform
- **Autohero** - Online car retail (B2C selling)

**What this means technically:**
- Users search for vehicles → Elasticsearch query
- Vehicle listings from multiple sources → Data pipeline
- 800+ microservices → Massive log volume
- Revenue depends on search working → Critical infrastructure

## What Your Lab Simulates

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                         AUTO1 PRODUCTION SIMULATION                              │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  USER JOURNEY:                                                                  │
│  ─────────────                                                                  │
│  1. User opens Autohero.com (your Frontend)                                    │
│  2. Types "BMW under €30,000 near Berlin"                                      │
│  3. Search API queries Elasticsearch                                            │
│  4. Results shown in < 100ms                                                    │
│  5. User clicks a vehicle → Event logged to Kafka                              │
│  6. Logstash processes event → Indexed in ES for analytics                     │
│  7. Kibana dashboards show search patterns                                      │
│  8. Alerts fire if error rate spikes                                            │
│                                                                                 │
│  INFRASTRUCTURE:                                                                │
│  ───────────────                                                                │
│  - Elasticsearch: 3-node cluster (search + logs)                               │
│  - Kafka: Event streaming buffer                                                │
│  - Logstash: ETL pipeline                                                       │
│  - Kibana: Monitoring & alerting                                                │
│  - Jenkins: CI/CD for operations                                                │
│  - Terraform: Infrastructure as Code                                            │
│  - Kubernetes: Container orchestration                                          │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘
```

---

# 2. THE RUNNING APPLICATION

## Quick Start (Docker - 5 minutes)

```bash
# Navigate to docker directory
cd auto1-production/docker

# Start everything
docker compose up -d

# Wait 2-3 minutes for ES to initialize
docker compose logs -f elasticsearch

# When you see "Cluster health status changed from [YELLOW] to [GREEN]"
# Press Ctrl+C and access the app
```

## Access Points

| Service | URL | What It Does |
|---------|-----|--------------|
| **Frontend** | http://localhost:3000 | AutoHero website - search for vehicles |
| **Search API** | http://localhost:8080/api/search?q=BMW | Backend API |
| **Kibana** | http://localhost:5601 | Monitoring, Dev Tools |
| **Jenkins** | http://localhost:8081 | CI/CD pipelines |
| **Elasticsearch** | http://localhost:9200 | Direct ES access |

## Demo Flow

### Step 1: Search for Vehicles

Open http://localhost:3000

1. Type "BMW" in search box
2. Click Search
3. See results + latency (e.g., "⚡ 45ms")
4. Filter by city: Berlin
5. Filter by max price: €30,000
6. Notice results update, latency displayed

**Interview talking point:**
> "When a user searches, the frontend calls our Search API, which builds an Elasticsearch query with filters. ES returns matching vehicles in ~50ms. That latency directly impacts user experience and conversion."

### Step 2: View the Data Pipeline

```bash
# See events flowing through Kafka
docker exec kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic search-events \
  --from-beginning \
  --max-messages 3
```

You'll see:
```json
{
  "event_type": "search",
  "query": "BMW",
  "results_count": 45,
  "latency_ms": 52,
  "timestamp": "2024-01-15T10:30:00Z"
}
```

**Interview talking point:**
> "Every search is logged to Kafka. This decouples the user request from analytics processing. If our analytics pipeline is slow, users don't notice - their search still returns fast."

### Step 3: Check Elasticsearch

```bash
# Cluster health
curl localhost:9200/_cluster/health?pretty

# Count vehicles
curl localhost:9200/vehicles/_count

# List all indices
curl localhost:9200/_cat/indices?v
```

**Interview talking point:**
> "We have the vehicles index for search, plus time-based indices for logs (logs-2024.01.15), searches, and events. Time-based indices make lifecycle management easy - we can delete old data by dropping entire indices."

### Step 4: Kibana Dev Tools

Open http://localhost:5601 → Dev Tools

```json
// Search for BMW in Berlin under €30,000
GET vehicles/_search
{
  "query": {
    "bool": {
      "must": [
        { "match": { "make": "BMW" } }
      ],
      "filter": [
        { "term": { "city": "Berlin" } },
        { "range": { "price": { "lte": 30000 } } }
      ]
    }
  },
  "sort": [
    { "price": "asc" }
  ]
}
```

**Interview talking point:**
> "I use bool queries with must for relevance scoring and filter for exact matches. Filters are cached and faster. For a search like 'BMW under €30,000 in Berlin', the text 'BMW' goes in must, the price and city go in filter."

---

# 3. ARCHITECTURE DEEP DIVE

## Complete Data Flow

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                              COMPLETE DATA FLOW                                          │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                         │
│  USER REQUEST FLOW (synchronous - must be fast):                                       │
│  ─────────────────────────────────────────────────                                     │
│                                                                                         │
│   Browser                  Frontend              Search API           Elasticsearch     │
│      │                        │                      │                     │            │
│      │  1. "Search BMW"       │                      │                     │            │
│      │ ─────────────────────▶ │                      │                     │            │
│      │                        │  2. GET /api/search  │                     │            │
│      │                        │ ───────────────────▶ │                     │            │
│      │                        │                      │  3. ES Query        │            │
│      │                        │                      │ ──────────────────▶ │            │
│      │                        │                      │                     │            │
│      │                        │                      │  4. Results (50ms)  │            │
│      │                        │                      │ ◀────────────────── │            │
│      │                        │  5. JSON Response    │                     │            │
│      │                        │ ◀─────────────────── │                     │            │
│      │  6. Display Results    │                      │                     │            │
│      │ ◀───────────────────── │                      │                     │            │
│      │                        │                      │                     │            │
│                                                                                         │
│  Total latency: ~100ms (must be fast for good UX)                                      │
│                                                                                         │
│                                                                                         │
│  EVENT FLOW (asynchronous - can be slower):                                            │
│  ───────────────────────────────────────────                                           │
│                                                                                         │
│   Search API             Kafka              Logstash            Elasticsearch           │
│      │                     │                   │                     │                  │
│      │  1. Search event    │                   │                     │                  │
│      │ ─────────────────▶  │                   │                     │                  │
│      │                     │                   │                     │                  │
│      │    (buffered)       │  2. Consume       │                     │                  │
│      │                     │ ────────────────▶ │                     │                  │
│      │                     │                   │                     │                  │
│      │                     │                   │  3. Transform       │                  │
│      │                     │                   │  & enrich           │                  │
│      │                     │                   │                     │                  │
│      │                     │                   │  4. Bulk index      │                  │
│      │                     │                   │ ──────────────────▶ │                  │
│      │                     │                   │                     │                  │
│      │                     │                   │                     │  searches-*      │
│      │                     │                   │                     │  index           │
│                                                                                         │
│  This can take seconds - user doesn't wait for it                                      │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

## Why This Architecture?

### Q: "Why separate the search path from the analytics path?"

**Your Answer:**
> "The user search must be fast - under 100ms. If we tried to log analytics synchronously, any slowdown in the logging system would slow down searches. 
>
> By sending events to Kafka asynchronously, the user gets their results immediately. The analytics pipeline can process at its own pace. If Logstash falls behind, events buffer in Kafka. Users never notice."

### Q: "Why Kafka and not just write directly to ES?"

**Your Answer:**
> "Three reasons:
>
> 1. **Buffering**: During traffic spikes, Kafka absorbs the load. ES can ingest at a steady rate instead of being overwhelmed.
>
> 2. **Decoupling**: If ES needs maintenance, events queue in Kafka. No data loss.
>
> 3. **Replay**: If I discover a bug in my Logstash pipeline, I can reset the consumer offset and reprocess the data. Can't do that with direct writes."

### Q: "Why 3 ES nodes?"

**Your Answer:**
> "Elasticsearch needs a quorum for master election - that's (n/2)+1 nodes. With 3 nodes, quorum is 2. This means:
>
> - 1 node can fail without losing availability
> - Proper cluster formation with master election
> - Data can be replicated (1 replica = data on 2 nodes)
>
> In production at AUTO1's scale, you'd have more - dedicated masters, separate hot/warm data nodes. But 3 is the minimum for a proper cluster."

---

# 4. POSTGRESQL - SOURCE OF TRUTH

## Why PostgreSQL + Elasticsearch?

**Interview Question:** "Why not just use Elasticsearch for everything?"

**Your Answer:**
> "ES is optimized for SEARCH, not for being a primary database.
>
> **PostgreSQL** is the source of truth:
> - ACID transactions (when you sell a vehicle, it's definitely sold)
> - Referential integrity (vehicle can't exist without a dealer)
> - Complex joins (get all vehicles with their inquiries and transactions)
> - Reliable writes (no data loss)
>
> **Elasticsearch** is for search:
> - Full-text search ('BMW sporty sedan')
> - Faceted filtering (make, price, city)
> - Aggregations (average price by make)
> - Sub-100ms response times
>
> We sync from PostgreSQL → Elasticsearch. This is called **CQRS** (Command Query Responsibility Segregation)."

## Data Flow

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                          DATA FLOW: PostgreSQL → Elasticsearch                           │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                         │
│   WRITE PATH (Commands):                                                               │
│   ─────────────────────                                                                │
│                                                                                         │
│   Dealer uploads       Admin API          PostgreSQL              Sync Service          │
│   vehicle listing                                                                       │
│        │                   │                   │                       │               │
│        │  POST /vehicle    │                   │                       │               │
│        │ ───────────────▶  │  INSERT INTO      │                       │               │
│        │                   │ ────────────────▶ │                       │               │
│        │                   │                   │                       │               │
│        │                   │                   │  Poll for changes     │               │
│        │                   │                   │ ◀─────────────────────│               │
│        │                   │                   │                       │               │
│        │                   │                   │  Sync to ES           │               │
│        │                   │                   │ ─────────────────────▶│──▶ ES        │
│                                                                                         │
│                                                                                         │
│   READ PATH (Queries):                                                                 │
│   ───────────────────                                                                  │
│                                                                                         │
│   User searches        Search API         Elasticsearch                                 │
│   "BMW Berlin"                                                                          │
│        │                   │                   │                                        │
│        │  GET /search      │                   │                                        │
│        │ ───────────────▶  │  ES Query         │                                        │
│        │                   │ ───────────────▶  │                                        │
│        │                   │                   │                                        │
│        │                   │  Results (50ms)   │                                        │
│        │                   │ ◀─────────────────│                                        │
│        │  JSON response    │                   │                                        │
│        │ ◀─────────────────│                   │                                        │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

## PostgreSQL Schema

```sql
-- Vehicle table - source of truth
CREATE TABLE vehicles (
    id UUID PRIMARY KEY,
    vehicle_id VARCHAR(20) UNIQUE NOT NULL,
    make VARCHAR(50) NOT NULL,
    model VARCHAR(100) NOT NULL,
    year INTEGER NOT NULL,
    price DECIMAL(12, 2) NOT NULL,
    mileage INTEGER NOT NULL,
    fuel_type VARCHAR(20),
    transmission VARCHAR(20),
    city VARCHAR(50) NOT NULL,
    latitude DECIMAL(10, 6),
    longitude DECIMAL(10, 6),
    available BOOLEAN DEFAULT true,
    features JSONB,          -- PostgreSQL native JSON
    created_at TIMESTAMP,
    updated_at TIMESTAMP,
    indexed_at TIMESTAMP     -- When synced to ES
);

-- Index for sync queries
CREATE INDEX idx_vehicles_updated ON vehicles(updated_at);
CREATE INDEX idx_vehicles_indexed ON vehicles(indexed_at);
```

**Interview Question:** "How do you know what to sync to Elasticsearch?"

**Your Answer:**
> "We track `updated_at` and `indexed_at` timestamps:
>
> ```sql
> -- Get vehicles that need syncing
> SELECT * FROM vehicles
> WHERE indexed_at IS NULL           -- Never synced
>    OR updated_at > indexed_at      -- Modified since last sync
> ```
>
> The sync service polls PostgreSQL every 30 seconds, finds changed records, bulk-indexes to ES, then updates `indexed_at`. This is eventual consistency - a few seconds delay is acceptable for search."

## Accessing PostgreSQL in the Lab

```bash
# Connect to PostgreSQL
docker exec -it postgres psql -U auto1 -d auto1

# Useful queries
\dt                                    -- List tables
SELECT COUNT(*) FROM vehicles;          -- Count vehicles
SELECT * FROM v_vehicles_by_make;       -- Stats by make
SELECT * FROM v_vehicles_by_city;       -- Stats by city

# Find unsynced vehicles
SELECT COUNT(*) FROM vehicles WHERE indexed_at IS NULL;

# Search in PostgreSQL (slower than ES)
SELECT * FROM vehicles
WHERE make = 'BMW' AND city = 'Berlin' AND price < 30000;
```

## Interview Talking Point

> "At AUTO1, vehicle data originates from dealers and partner platforms. It goes into PostgreSQL first - that's the authoritative record. Then our sync service pushes changes to Elasticsearch for search. 
>
> If ES went down, we'd lose search but not data. We could rebuild the ES index from PostgreSQL. The database is the recovery point."

---

# 5. TERRAFORM WALKTHROUGH

## Why Terraform?

**Interview Question:** "Why Terraform?"

**Your Answer:**
> "We need infrastructure as code for:
>
> 1. **Version control** - I can see who changed what, when, and why
> 2. **Reproducibility** - Same code creates identical environments
> 3. **Review process** - PRs for infrastructure changes
> 4. **Multi-cloud** - Same tool for AWS and GCP (AUTO1 uses both)
>
> CloudFormation is AWS-only. Ansible is for configuration, not provisioning. Terraform is the right tool for infrastructure."

## State Management

```hcl
# terraform/bootstrap/main.tf

# S3 bucket for state
resource "aws_s3_bucket" "terraform_state" {
  bucket = "auto1-lab-terraform-state-${data.aws_caller_identity.current.account_id}"
}

# WHY include account ID?
# S3 bucket names are globally unique across ALL AWS accounts.
# Including account ID ensures uniqueness.

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# WHY versioning?
# If state gets corrupted, I can restore a previous version.
# This has saved teams from disasters.

resource "aws_dynamodb_table" "terraform_locks" {
  name         = "auto1-lab-terraform-locks"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"
  
  attribute {
    name = "LockID"
    type = "S"
  }
}

# WHY DynamoDB?
# Prevents concurrent terraform apply.
# If two engineers run apply simultaneously, one waits.
# Prevents race conditions that corrupt state.
```

**Interview Question:** "What happens if two people run terraform apply at the same time?"

**Your Answer:**
> "With DynamoDB locking, the first one acquires a lock. The second sees 'Error acquiring state lock' and has to wait. 
>
> The lock contains who holds it and when. If someone's terraform crashes mid-apply, we can force-unlock, but we investigate first to understand the state."

## VPC Design

```hcl
# terraform/main.tf

# Public subnets - for resources needing internet access
resource "aws_subnet" "public" {
  count                   = 2
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.${count.index + 1}.0/24"
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true
}

# WHY public subnets?
# Load balancers need public IPs to receive traffic
# NAT Gateway needs public IP to route private subnet traffic

# Private subnets - for internal resources
resource "aws_subnet" "private" {
  count             = 2
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.${count.index + 10}.0/24"
  availability_zone = data.aws_availability_zones.available.names[count.index]
}

# WHY private subnets?
# EKS nodes don't need public IPs
# More secure - no direct internet access
# All outbound goes through NAT (can be monitored/logged)
```

**Interview Question:** "Why private subnets for EKS nodes?"

**Your Answer:**
> "Security. EKS nodes don't need direct internet access. They:
>
> - Pull images through NAT gateway
> - Communicate with EKS API through private endpoint
> - Receive traffic through load balancers only
>
> No public IPs means attackers can't SSH directly to nodes. It's defense in depth."

---

# 6. KUBERNETES WALKTHROUGH

## StatefulSet for Elasticsearch

```yaml
# kubernetes/all-services.yaml

apiVersion: apps/v1
kind: StatefulSet  # NOT Deployment
metadata:
  name: elasticsearch
spec:
  serviceName: elasticsearch-headless  # Required for stable DNS
  replicas: 3
  selector:
    matchLabels:
      app: elasticsearch
  template:
    spec:
      containers:
        - name: elasticsearch
          image: docker.elastic.co/elasticsearch/elasticsearch:8.11.0
          env:
            - name: node.name
              valueFrom:
                fieldRef:
                  fieldPath: metadata.name  # Gets pod name
            - name: discovery.seed_hosts
              value: "elasticsearch-0.elasticsearch-headless,elasticsearch-1.elasticsearch-headless,elasticsearch-2.elasticsearch-headless"
```

**Interview Question:** "Why StatefulSet instead of Deployment?"

**Your Answer:**
> "Elasticsearch needs three things only StatefulSet provides:
>
> 1. **Stable network identity**: ES nodes discover each other by hostname. elasticsearch-1 must stay elasticsearch-1 after restart. Deployment would give random names.
>
> 2. **Stable storage**: Each ES node has its own data. Pod must mount the SAME volume after restart. StatefulSet binds each pod to its specific PVC.
>
> 3. **Ordered operations**: When scaling down, remove newest first (es-2 before es-1). Gives cluster time to relocate data. StatefulSet handles this automatically."

## Headless Service

```yaml
apiVersion: v1
kind: Service
metadata:
  name: elasticsearch-headless
spec:
  clusterIP: None  # THIS MAKES IT HEADLESS
  ports:
    - port: 9200
      name: http
    - port: 9300
      name: transport
  selector:
    app: elasticsearch
```

**Interview Question:** "What's a headless service and why use it?"

**Your Answer:**
> "Normal service has a ClusterIP - requests go to the service IP and get load-balanced to pods. 
>
> Headless service (clusterIP: None) doesn't have a service IP. Instead, DNS returns all pod IPs directly. This lets ES nodes find each other:
>
> - elasticsearch-0.elasticsearch-headless → 10.0.10.15
> - elasticsearch-1.elasticsearch-headless → 10.0.11.23
>
> ES uses these DNS names in discovery.seed_hosts to form a cluster."

## Persistent Volumes

```yaml
volumeClaimTemplates:
  - metadata:
      name: data
    spec:
      accessModes: ["ReadWriteOnce"]
      storageClassName: gp2  # AWS EBS
      resources:
        requests:
          storage: 20Gi
```

**Interview Question:** "What happens to ES data when a pod dies?"

**Your Answer:**
> "Data survives. Here's the flow:
>
> 1. Pod elasticsearch-1 dies
> 2. StatefulSet creates NEW pod named elasticsearch-1 (same name)
> 3. New pod mounts existing PVC 'data-elasticsearch-1'
> 4. ES node starts with all its data intact
> 5. Node rejoins cluster
>
> The PVC persists independently of the pod. That's the whole point of StatefulSet - stable identity and storage."

---

# 7. ELASTICSEARCH WALKTHROUGH

## Index Mapping

```json
PUT vehicles/_mapping
{
  "properties": {
    "make": {
      "type": "text",
      "fields": {
        "keyword": { "type": "keyword" }
      }
    },
    "model": {
      "type": "text",
      "fields": {
        "keyword": { "type": "keyword" }
      }
    },
    "price": { "type": "float" },
    "year": { "type": "integer" },
    "city": { "type": "keyword" },
    "location": { "type": "geo_point" }
  }
}
```

**Interview Question:** "Why both text and keyword for make/model?"

**Your Answer:**
> "Different use cases:
>
> - **text**: For full-text search. 'BMW 320i' can match search for 'bmw' (analyzed, tokenized, lowercased)
>
> - **keyword**: For exact match, sorting, aggregations. 'Show me count by make' needs exact values, not analyzed.
>
> Multi-field mapping gives us both. Search uses make (text), aggregations use make.keyword."

## ILM Policy

```json
PUT _ilm/policy/logs-policy
{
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
          "shrink": { "number_of_shards": 1 },
          "forcemerge": { "max_num_segments": 1 }
        }
      },
      "delete": {
        "min_age": "90d",
        "actions": { "delete": {} }
      }
    }
  }
}
```

**Interview Question:** "Walk me through your ILM policy."

**Your Answer:**
> "We have three phases:
>
> **Hot (0-7 days)**: Active indexing. Rollover at 50GB or 7 days - whichever comes first. Multiple shards for write performance.
>
> **Warm (7-90 days)**: Read-only queries. Shrink to 1 shard, forcemerge to 1 segment. This dramatically reduces resource usage for older data.
>
> **Delete (90+ days)**: Compliance says we keep logs 90 days. After that, automatic deletion.
>
> This balances search performance, storage costs, and compliance requirements."

## Rolling Restart Procedure

```bash
# 1. Verify cluster is GREEN
curl localhost:9200/_cluster/health

# 2. Disable shard allocation
curl -X PUT "localhost:9200/_cluster/settings" -H 'Content-Type: application/json' -d '
{
  "persistent": {
    "cluster.routing.allocation.enable": "primaries"
  }
}'

# 3. Stop node
docker stop es03

# 4. Start node
docker start es03

# 5. Wait for node to rejoin
curl localhost:9200/_cat/nodes?v

# 6. Re-enable allocation
curl -X PUT "localhost:9200/_cluster/settings" -H 'Content-Type: application/json' -d '
{
  "persistent": {
    "cluster.routing.allocation.enable": "all"
  }
}'

# 7. Wait for GREEN
watch 'curl -s localhost:9200/_cluster/health | jq "{status, relocating_shards}"'

# 8. Repeat for next node
```

**Interview Question:** "Why disable allocation during restart?"

**Your Answer:**
> "When a node goes down, ES normally starts relocating shards to other nodes - that's self-healing. But during a planned restart, the node is coming back in a minute.
>
> If we let ES relocate shards:
> 1. Wastes network bandwidth moving data
> 2. Wastes disk I/O
> 3. Node comes back, shards move AGAIN
>
> Disabling allocation tells ES 'wait, this is temporary'. Shards stay put. Node comes back, everything's where it was."

---

# 8. DATA PIPELINE WALKTHROUGH

## Kafka Topics

```bash
# In our lab, we have:
app-logs       # Application logs from all services
search-events  # User search queries and results
vehicle-events # Vehicle views, inquiries, etc.
```

**Interview Question:** "How do you monitor Kafka health?"

**Your Answer:**
> "Key metrics:
>
> 1. **Consumer lag**: `kafka-consumer-groups --describe --group logstash-app-logs`
>    - LAG column shows messages waiting to be processed
>    - High lag = consumer can't keep up
>
> 2. **Under-replicated partitions**: Should be 0
>
> 3. **Broker availability**: All brokers in ISR
>
> When I see high consumer lag, I check the consumer (Logstash). Is it slow? Is ES rejecting writes? That's usually the bottleneck."

## Logstash Pipeline

```ruby
# docker/logstash/pipeline/auto1.conf

input {
  kafka {
    bootstrap_servers => "kafka:29092"
    topics => ["app-logs"]
    group_id => "logstash-app-logs"  # Consumer group
    codec => json
    auto_offset_reset => "earliest"   # Start from beginning on first run
  }
}

filter {
  # Uppercase log level for consistency
  if [level] {
    mutate { uppercase => ["level"] }
  }
  
  # Add processing metadata
  mutate {
    add_field => {
      "processed_at" => "%{@timestamp}"
      "pipeline" => "auto1-etl"
    }
  }
  
  # Categorize by severity
  if [level] == "ERROR" {
    mutate { add_tag => ["error", "alert"] }
  }
}

output {
  elasticsearch {
    hosts => ["http://es01:9200"]
    index => "logs-%{+YYYY.MM.dd}"  # Date-based index
  }
}
```

**Interview Question:** "Why date-based indices?"

**Your Answer:**
> "Several benefits:
>
> 1. **Lifecycle management**: Delete old data by dropping entire indices. Much faster than delete-by-query.
>
> 2. **Query performance**: Searching 'last 7 days' only hits 7 indices, not the entire dataset.
>
> 3. **ILM integration**: ILM policies work on indices. Easy to say 'indices older than 90 days → delete'.
>
> 4. **Shard sizing**: Each day gets fresh shards at the right size."

---

# 9. JENKINS & AUTOMATION

## ES Health Check Pipeline

```groovy
pipeline {
    agent any
    
    triggers {
        cron('*/15 * * * *')  // Every 15 minutes
    }
    
    stages {
        stage('Check Cluster Health') {
            steps {
                script {
                    def health = sh(
                        script: 'curl -s http://elasticsearch:9200/_cluster/health | jq -r ".status"',
                        returnStdout: true
                    ).trim()
                    
                    if (health == 'red') {
                        error("CRITICAL: Cluster is RED!")
                    } else if (health == 'yellow') {
                        unstable("WARNING: Cluster is YELLOW")
                    }
                    echo "Cluster status: ${health}"
                }
            }
        }
        
        stage('Check Unassigned Shards') {
            steps {
                script {
                    def unassigned = sh(
                        script: 'curl -s http://elasticsearch:9200/_cluster/health | jq ".unassigned_shards"',
                        returnStdout: true
                    ).trim().toInteger()
                    
                    if (unassigned > 0) {
                        echo "WARNING: ${unassigned} unassigned shards"
                    }
                }
            }
        }
    }
    
    post {
        failure {
            // Send alert to Slack/PagerDuty
            echo "ALERT: ES health check failed!"
        }
    }
}
```

**Interview Question:** "Why automate ES operations in Jenkins?"

**Your Answer:**
> "Consistency and auditability.
>
> 1. **Same steps every time**: Rolling restart always follows the same procedure. No forgotten steps.
>
> 2. **Audit trail**: Every run is logged. Who ran it, when, what was the output.
>
> 3. **No tribal knowledge**: New team members run the same pipelines. Procedure is code, not in someone's head.
>
> 4. **Approval gates**: Production operations can require manual approval between stages.
>
> 5. **Notifications**: Team knows when operations complete or fail."

---

# 10. INTERVIEW QUESTIONS & ANSWERS

## Cluster goes RED - What do you do?

> "Don't panic. RED means primaries are unassigned, but cluster is partially functional.
>
> 1. **Assess scope**: `_cluster/health` shows how many shards affected
>
> 2. **Find the problem**: `_cat/shards?v` shows which shards are unassigned. `_cluster/allocation/explain` tells me WHY.
>
> 3. **Common causes**:
>    - Node down → bring it back or wait for timeout
>    - Disk full → free space, check watermarks
>    - Allocation disabled → re-enable it
>
> 4. **Fix based on cause**, then monitor recovery
>
> I've handled this at Deltek. Most recent was disk watermark - freed space by deleting old indices, adjusted ILM retention."

## How do you handle ES upgrades?

> "Rolling upgrade:
>
> 1. **Prepare**: Snapshot backup, test in staging, runbook ready
>
> 2. **Disable allocation**: Prevents unnecessary shard movement
>
> 3. **One node at a time**: Stop, upgrade, start, verify rejoined
>
> 4. **Re-enable allocation**: Let shards rebalance
>
> 5. **Verify GREEN**: Only then move to next node
>
> I've done 7.x to 8.x upgrades with zero downtime following this procedure."

## Explain your data pipeline

> "Apps → Kafka → Logstash → Elasticsearch
>
> **Kafka** buffers events. Decouples producers from consumers. If ES is slow, Kafka absorbs the backlog.
>
> **Logstash** transforms data - parsing JSON, converting types, adding metadata. Consumer group tracks what's been processed.
>
> **Elasticsearch** indexes for search and analytics.
>
> I monitor consumer lag to catch issues early. High lag usually means ES is the bottleneck."

## Why Terraform state in S3?

> "Team collaboration and safety.
>
> - **Remote state**: Team shares single source of truth
> - **Versioning**: Can rollback if state corrupted
> - **Locking**: DynamoDB prevents concurrent applies
> - **Security**: Encrypted, access controlled
>
> Local state breaks when teams collaborate. S3 backend solves this."

---

# 11. YOUR DAY-TO-DAY STORY

## Morning Routine

> "I start by checking Kibana dashboards:
> - Cluster health (green/yellow/red)
> - Ingestion rate (are logs flowing?)
> - Search latency (any slow queries?)
> - Disk usage (approaching watermarks?)
>
> If anything's off, I investigate before it becomes an incident."

## Core Work

> "My work falls into:
>
> 1. **Cluster operations**: Rolling restarts, node management, troubleshooting
>
> 2. **Index management**: Templates, mappings, ILM policies
>
> 3. **Pipeline work**: Logstash configs, ingestion issues
>
> 4. **Automation**: Jenkins pipelines, monitoring, alerting"

## Key Accomplishment

> "Upgraded our production cluster from ES 7.x to 8.x:
>
> - Zero downtime
> - No data loss  
> - 15% query performance improvement
>
> Key was preparation - we spent more time testing than actually upgrading. The upgrade itself was uneventful, which is exactly what you want."

---

## Your Closing Statement

> "I bring production ES experience at scale - 10+ nodes, multiple clusters. I understand the full pipeline from Kafka through Logstash to ES. I automate operations rather than doing things manually.
>
> What excites me about AUTO1 is that search is your product. When a user searches 'BMW under €30,000 near Berlin', that's an ES query. Performance directly impacts revenue. That's the kind of impact I want."
