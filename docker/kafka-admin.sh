#!/bin/bash
# =============================================================================
# AUTO1 LAB - KAFKA ADMIN COMMANDS
# =============================================================================
# Quick commands for Kafka administration
# Usage: ./kafka-admin.sh [command]
# =============================================================================

KAFKA_CONTAINER="kafka"
KAFKA_BOOTSTRAP="localhost:9092"

case "$1" in
    topics)
        echo "=== Kafka Topics ==="
        docker exec $KAFKA_CONTAINER kafka-topics \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --list
        ;;
    
    describe)
        if [ -z "$2" ]; then
            echo "Usage: $0 describe <topic>"
            exit 1
        fi
        echo "=== Topic: $2 ==="
        docker exec $KAFKA_CONTAINER kafka-topics \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --describe --topic "$2"
        ;;
    
    groups)
        echo "=== Consumer Groups ==="
        docker exec $KAFKA_CONTAINER kafka-consumer-groups \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --list
        ;;
    
    lag)
        if [ -z "$2" ]; then
            echo "=== All Consumer Group Lag ==="
            for group in $(docker exec $KAFKA_CONTAINER kafka-consumer-groups --bootstrap-server $KAFKA_BOOTSTRAP --list); do
                echo ""
                echo "--- Group: $group ---"
                docker exec $KAFKA_CONTAINER kafka-consumer-groups \
                    --bootstrap-server $KAFKA_BOOTSTRAP \
                    --describe --group "$group"
            done
        else
            echo "=== Consumer Group: $2 ==="
            docker exec $KAFKA_CONTAINER kafka-consumer-groups \
                --bootstrap-server $KAFKA_BOOTSTRAP \
                --describe --group "$2"
        fi
        ;;
    
    consume)
        if [ -z "$2" ]; then
            echo "Usage: $0 consume <topic> [count]"
            exit 1
        fi
        COUNT="${3:-5}"
        echo "=== Consuming $COUNT messages from $2 ==="
        docker exec $KAFKA_CONTAINER kafka-console-consumer \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --topic "$2" \
            --from-beginning \
            --max-messages "$COUNT"
        ;;
    
    produce)
        if [ -z "$2" ]; then
            echo "Usage: $0 produce <topic>"
            echo "Then type messages, Ctrl+C to exit"
            exit 1
        fi
        echo "=== Producing to $2 (type messages, Ctrl+C to exit) ==="
        docker exec -it $KAFKA_CONTAINER kafka-console-producer \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --topic "$2"
        ;;
    
    create-topic)
        if [ -z "$2" ]; then
            echo "Usage: $0 create-topic <topic> [partitions] [replication]"
            exit 1
        fi
        PARTITIONS="${3:-3}"
        REPLICATION="${4:-1}"
        echo "=== Creating topic $2 ==="
        docker exec $KAFKA_CONTAINER kafka-topics \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --create --topic "$2" \
            --partitions "$PARTITIONS" \
            --replication-factor "$REPLICATION"
        ;;
    
    delete-topic)
        if [ -z "$2" ]; then
            echo "Usage: $0 delete-topic <topic>"
            exit 1
        fi
        echo "=== Deleting topic $2 ==="
        docker exec $KAFKA_CONTAINER kafka-topics \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --delete --topic "$2"
        ;;
    
    reset-offset)
        if [ -z "$2" ] || [ -z "$3" ]; then
            echo "Usage: $0 reset-offset <group> <topic>"
            exit 1
        fi
        echo "=== Resetting offset for $2 on $3 ==="
        docker exec $KAFKA_CONTAINER kafka-consumer-groups \
            --bootstrap-server $KAFKA_BOOTSTRAP \
            --group "$2" \
            --topic "$3" \
            --reset-offsets \
            --to-earliest \
            --execute
        ;;
    
    *)
        echo "AUTO1 Lab - Kafka Admin Commands"
        echo ""
        echo "Usage: $0 <command> [args]"
        echo ""
        echo "Topic Commands:"
        echo "  topics                    - List all topics"
        echo "  describe <topic>          - Describe a topic"
        echo "  create-topic <topic>      - Create a topic"
        echo "  delete-topic <topic>      - Delete a topic"
        echo ""
        echo "Consumer Commands:"
        echo "  groups                    - List consumer groups"
        echo "  lag [group]               - Show consumer lag"
        echo "  reset-offset <group> <topic> - Reset offset to beginning"
        echo ""
        echo "Message Commands:"
        echo "  consume <topic> [count]   - Consume messages"
        echo "  produce <topic>           - Produce messages interactively"
        echo ""
        echo "Examples:"
        echo "  $0 topics"
        echo "  $0 lag logstash-app-logs"
        echo "  $0 consume app-logs 10"
        echo ""
        ;;
esac
