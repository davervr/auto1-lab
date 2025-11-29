#!/bin/bash
# =============================================================================
# AUTO1 LAB - START LOCAL ENVIRONMENT
# =============================================================================
# Starts all services using Docker Compose
# =============================================================================

set -e

echo "=============================================="
echo "  AUTO1 Lab - Starting Local Environment"
echo "=============================================="
echo ""

# Check Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker first."
    exit 1
fi

if ! docker info &> /dev/null; then
    echo "❌ Docker daemon is not running. Please start Docker."
    exit 1
fi

# Check memory
TOTAL_MEM=$(free -g | awk '/^Mem:/{print $2}')
if [ "$TOTAL_MEM" -lt 12 ]; then
    echo "⚠️  Warning: Less than 12GB RAM detected. ES may struggle."
    echo "   Recommended: 16GB RAM"
    echo ""
fi

# Set vm.max_map_count for Elasticsearch
echo "[Setup] Configuring system for Elasticsearch..."
if [ "$(sysctl -n vm.max_map_count)" -lt 262144 ]; then
    echo "Setting vm.max_map_count=262144..."
    sudo sysctl -w vm.max_map_count=262144
fi

# Navigate to docker directory
cd "$(dirname "$0")"

echo ""
echo "[Docker] Pulling images..."
docker compose pull

echo ""
echo "[Docker] Starting services..."
docker compose up -d

echo ""
echo "[Wait] Waiting for Elasticsearch cluster to form..."
echo "       This may take 2-3 minutes..."

# Wait for ES to be healthy
for i in {1..60}; do
    if curl -s http://localhost:9200/_cluster/health | grep -q '"status":"green"\|"status":"yellow"'; then
        echo ""
        echo "✅ Elasticsearch is ready!"
        break
    fi
    echo -n "."
    sleep 5
done

echo ""
echo "[Status] Checking all services..."
docker compose ps

echo ""
echo "=============================================="
echo "  LAB STARTED SUCCESSFULLY!"
echo "=============================================="
echo ""
echo "  Access URLs:"
echo "  ─────────────────────────────────────────"
echo "  🌐 Frontend:      http://localhost:3000"
echo "  🔍 Search API:    http://localhost:8080/api/search?q=BMW"
echo "  📊 Kibana:        http://localhost:5601"
echo "  🔧 Jenkins:       http://localhost:8081"
echo "  📈 Elasticsearch: http://localhost:9200"
echo ""
echo "  Quick Tests:"
echo "  ─────────────────────────────────────────"
echo "  curl localhost:9200/_cluster/health?pretty"
echo "  curl localhost:9200/vehicles/_count"
echo "  curl 'localhost:8080/api/search?q=BMW&city=Berlin'"
echo ""
echo "  Logs:"
echo "  ─────────────────────────────────────────"
echo "  docker compose logs -f elasticsearch"
echo "  docker compose logs -f search-api"
echo ""
echo "=============================================="
