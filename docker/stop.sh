#!/bin/bash
# =============================================================================
# AUTO1 LAB - STOP LOCAL ENVIRONMENT
# =============================================================================
# Stops all services (keeps data)
# =============================================================================

cd "$(dirname "$0")"

echo "Stopping AUTO1 Lab..."
docker compose down

echo ""
echo "✅ All services stopped."
echo "   Data volumes preserved."
echo ""
echo "To restart: ./start.sh"
echo "To delete all data: ./reset.sh"
