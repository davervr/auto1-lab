#!/bin/bash
# =============================================================================
# AUTO1 LAB - RESET ENVIRONMENT
# =============================================================================
# Stops all services AND deletes all data
# =============================================================================

cd "$(dirname "$0")"

echo "⚠️  This will DELETE all data (ES indices, Kafka topics, Jenkins config)"
read -p "Are you sure? (y/n) " -n 1 -r
echo

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Stopping and removing all containers and volumes..."
    docker compose down -v
    
    echo ""
    echo "✅ All services stopped and data deleted."
    echo "   Run ./start.sh to start fresh."
else
    echo "Cancelled."
fi
