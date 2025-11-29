#!/bin/bash
# =============================================================================
# AUTO1 LAB - ELASTICSEARCH ADMIN COMMANDS
# =============================================================================
# Quick commands for ES administration
# Usage: ./es-admin.sh [command]
# =============================================================================

ES_HOST="${ES_HOST:-http://localhost:9200}"

case "$1" in
    health)
        echo "=== Cluster Health ==="
        curl -s "$ES_HOST/_cluster/health?pretty"
        ;;
    
    nodes)
        echo "=== Cluster Nodes ==="
        curl -s "$ES_HOST/_cat/nodes?v"
        ;;
    
    indices)
        echo "=== Indices ==="
        curl -s "$ES_HOST/_cat/indices?v&s=index"
        ;;
    
    shards)
        echo "=== Shard Allocation ==="
        curl -s "$ES_HOST/_cat/shards?v&s=index"
        ;;
    
    allocation)
        echo "=== Allocation Status ==="
        curl -s "$ES_HOST/_cat/allocation?v"
        ;;
    
    unassigned)
        echo "=== Unassigned Shards ==="
        curl -s "$ES_HOST/_cat/shards?v" | grep UNASSIGNED
        ;;
    
    explain)
        echo "=== Allocation Explain ==="
        curl -s "$ES_HOST/_cluster/allocation/explain?pretty"
        ;;
    
    ilm)
        echo "=== ILM Policies ==="
        curl -s "$ES_HOST/_ilm/policy?pretty"
        ;;
    
    stats)
        echo "=== Cluster Stats ==="
        curl -s "$ES_HOST/_cluster/stats?pretty" | head -50
        ;;
    
    disable-allocation)
        echo "=== Disabling Shard Allocation ==="
        curl -X PUT "$ES_HOST/_cluster/settings" \
            -H "Content-Type: application/json" \
            -d '{"persistent":{"cluster.routing.allocation.enable":"primaries"}}'
        echo ""
        ;;
    
    enable-allocation)
        echo "=== Enabling Shard Allocation ==="
        curl -X PUT "$ES_HOST/_cluster/settings" \
            -H "Content-Type: application/json" \
            -d '{"persistent":{"cluster.routing.allocation.enable":"all"}}'
        echo ""
        ;;
    
    create-ilm)
        echo "=== Creating logs-policy ILM ==="
        curl -X PUT "$ES_HOST/_ilm/policy/logs-policy" \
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
        echo ""
        ;;
    
    vehicles-count)
        echo "=== Vehicle Count ==="
        curl -s "$ES_HOST/vehicles/_count?pretty"
        ;;
    
    search-bmw)
        echo "=== Search BMW ==="
        curl -s "$ES_HOST/vehicles/_search?pretty" \
            -H "Content-Type: application/json" \
            -d '{"query":{"match":{"make":"BMW"}},"size":5}'
        ;;
    
    *)
        echo "AUTO1 Lab - ES Admin Commands"
        echo ""
        echo "Usage: $0 <command>"
        echo ""
        echo "Cluster Commands:"
        echo "  health          - Show cluster health"
        echo "  nodes           - List cluster nodes"
        echo "  stats           - Show cluster statistics"
        echo ""
        echo "Index Commands:"
        echo "  indices         - List all indices"
        echo "  shards          - Show shard allocation"
        echo "  allocation      - Show allocation status"
        echo "  unassigned      - Show unassigned shards"
        echo "  explain         - Explain allocation issues"
        echo ""
        echo "ILM Commands:"
        echo "  ilm             - List ILM policies"
        echo "  create-ilm      - Create logs-policy"
        echo ""
        echo "Operations:"
        echo "  disable-allocation  - Disable shard allocation (for rolling restart)"
        echo "  enable-allocation   - Enable shard allocation"
        echo ""
        echo "Data Commands:"
        echo "  vehicles-count  - Count vehicles"
        echo "  search-bmw      - Search for BMW vehicles"
        echo ""
        ;;
esac
