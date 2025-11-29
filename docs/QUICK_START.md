# AUTO1 Lab - Quick Start Guide
## Run the Complete Production Simulation

---

## What You Get

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                    COMPLETE RUNNING APPLICATION                                  │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│   🌐 FRONTEND (http://localhost:3000)                                          │
│   └── AutoHero website clone - search for vehicles                             │
│                                                                                 │
│   🔍 SEARCH API (http://localhost:8080)                                        │
│   └── Python/Flask backend querying Elasticsearch                              │
│                                                                                 │
│   📊 ELASTICSEARCH (http://localhost:9200)                                     │
│   └── 3-node cluster with 500 vehicles pre-loaded                             │
│                                                                                 │
│   📈 KIBANA (http://localhost:5601)                                            │
│   └── Dashboards, monitoring, Dev Tools                                        │
│                                                                                 │
│   📨 KAFKA (localhost:9092)                                                    │
│   └── Event streaming - logs, search events, vehicle events                    │
│                                                                                 │
│   🔄 LOGSTASH                                                                   │
│   └── ETL pipeline processing all events                                       │
│                                                                                 │
│   🔧 JENKINS (http://localhost:8081)                                           │
│   └── CI/CD pipelines                                                          │
│                                                                                 │
│   📝 LOG GENERATOR                                                              │
│   └── Simulates production traffic (searches, views, errors)                   │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘
```

---

## Requirements

- Docker & Docker Compose
- 16GB RAM (ES needs memory)
- 20GB free disk space

---

## Quick Start

### Step 1: Prepare Files

```bash
# Create directory
mkdir -p ~/auto1-lab
cd ~/auto1-lab

# Extract the package (or copy files)
unzip auto1-production-aws.zip
cd auto1-production/docker
```

### Step 2: Start Everything

```bash
# Start all services
docker compose up -d

# Watch the logs
docker compose logs -f

# Or watch specific service
docker compose logs -f elasticsearch
```

### Step 3: Wait for Services (2-3 minutes)

```bash
# Check if ES is ready
curl localhost:9200/_cluster/health?pretty

# Should show: "status": "green" or "yellow"
```

### Step 4: Access the Application

| Service | URL | What It Is |
|---------|-----|------------|
| **Frontend** | http://localhost:3000 | AutoHero website - search for cars |
| **API** | http://localhost:8080 | Search API (try /api/search?q=BMW) |
| **Kibana** | http://localhost:5601 | Dashboards, Dev Tools |
| **Jenkins** | http://localhost:8081 | CI/CD pipelines |
| **ES** | http://localhost:9200 | Elasticsearch API |

---

## Try It Out

### 1. Search for Vehicles

Open http://localhost:3000 and:
- Search for "BMW"
- Filter by city: Berlin
- Filter by price: max €30,000
- See search latency in milliseconds

### 2. Check Elasticsearch

```bash
# Cluster health
curl localhost:9200/_cluster/health?pretty

# List indices
curl localhost:9200/_cat/indices?v

# Count vehicles
curl localhost:9200/vehicles/_count?pretty

# Search directly
curl "localhost:9200/vehicles/_search?q=make:BMW&pretty"
```

### 3. View in Kibana

1. Open http://localhost:5601
2. Go to **Dev Tools** (left menu)
3. Try queries:

```json
GET vehicles/_search
{
  "query": {
    "bool": {
      "filter": [
        { "term": { "city": "Berlin" } },
        { "range": { "price": { "lte": 30000 } } }
      ]
    }
  }
}
```

### 4. Check Kafka Events

```bash
# List topics
docker exec kafka kafka-topics --bootstrap-server localhost:9092 --list

# See events flowing
docker exec kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic app-logs \
  --from-beginning \
  --max-messages 5
```

### 5. Check Logstash Processing

```bash
# View Logstash logs
docker logs logstash --tail 50

# Check processed data in ES
curl "localhost:9200/logs-*/_count?pretty"
curl "localhost:9200/searches-*/_count?pretty"
```

---

## Data Flow Demonstration

When you search on the frontend:

```
1. YOU: Type "BMW" and click Search

2. FRONTEND → API
   GET /api/search?q=BMW
   
3. API → ELASTICSEARCH
   POST /vehicles/_search
   { "query": { "multi_match": { "query": "BMW" } } }
   
4. ELASTICSEARCH → API
   Returns matching vehicles (latency ~20-50ms)
   
5. API → KAFKA
   Produces search event to 'search-events' topic
   
6. KAFKA → LOGSTASH
   Consumer reads the event
   
7. LOGSTASH → ELASTICSEARCH
   Indexes to 'searches-YYYY.MM.dd' index
   
8. YOU
   See results + latency on screen
```

---

## Useful Commands

```bash
# Check all containers
docker compose ps

# View logs
docker compose logs -f [service]

# Restart a service
docker compose restart elasticsearch

# Stop everything
docker compose down

# Stop and delete data
docker compose down -v

# ES cluster health
curl localhost:9200/_cluster/health?pretty

# ES nodes
curl localhost:9200/_cat/nodes?v

# Kafka consumer lag
docker exec kafka kafka-consumer-groups \
  --bootstrap-server localhost:9092 \
  --describe --group logstash-app-logs
```

---

## Interview Demo Points

When showing this lab:

1. **"This is the full AUTO1 stack"**
   - 3-node ES cluster (StatefulSet in K8s version)
   - Kafka for event streaming
   - Logstash for ETL
   - Real search application

2. **"I can show you the data flow"**
   - Search on frontend
   - Show API logs
   - Show event in Kafka
   - Show indexed in ES

3. **"I can demonstrate operations"**
   - Rolling restart (docker compose restart es01)
   - Check cluster recovers
   - Show ILM policies in Kibana

4. **"I understand the architecture"**
   - Why Kafka buffers the data
   - Why StatefulSet for ES
   - Why date-based indices

---

## Troubleshooting

### ES won't start
```bash
# Check logs
docker logs es01

# Common fix: increase vm.max_map_count
sudo sysctl -w vm.max_map_count=262144
```

### Out of memory
```bash
# Check memory usage
docker stats

# Reduce ES heap (edit docker-compose.yml)
ES_JAVA_OPTS=-Xms512m -Xmx512m
```

### Frontend can't reach API
```bash
# Check API is running
curl localhost:8080/health

# Check nginx logs
docker logs frontend
```
