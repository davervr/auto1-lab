#!/usr/bin/env python3
"""
PostgreSQL to Elasticsearch Sync Service

This simulates how AUTO1 keeps Elasticsearch in sync with their primary database.

DATA FLOW:
1. Vehicle data is the SOURCE OF TRUTH in PostgreSQL
2. This service syncs changes to Elasticsearch for SEARCH
3. Search queries go to ES (fast)
4. Writes go to PostgreSQL (consistent)

This pattern is called CQRS (Command Query Responsibility Segregation):
- Commands (writes) → PostgreSQL
- Queries (reads/search) → Elasticsearch
"""

import os
import time
import json
import logging
from datetime import datetime
import psycopg2
from psycopg2.extras import RealDictCursor
from elasticsearch import Elasticsearch, helpers
from kafka import KafkaProducer

# Configuration
POSTGRES_HOST = os.getenv('POSTGRES_HOST', 'postgres')
POSTGRES_DB = os.getenv('POSTGRES_DB', 'auto1')
POSTGRES_USER = os.getenv('POSTGRES_USER', 'auto1')
POSTGRES_PASSWORD = os.getenv('POSTGRES_PASSWORD', 'auto1secret')
ES_HOST = os.getenv('ES_HOST', 'http://es01:9200')
KAFKA_HOST = os.getenv('KAFKA_HOST', 'kafka:29092')
SYNC_INTERVAL = int(os.getenv('SYNC_INTERVAL', '30'))  # seconds
BATCH_SIZE = int(os.getenv('BATCH_SIZE', '100'))

# Logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


def wait_for_postgres():
    """Wait for PostgreSQL to be ready"""
    logger.info(f"Connecting to PostgreSQL at {POSTGRES_HOST}...")
    for i in range(30):
        try:
            conn = psycopg2.connect(
                host=POSTGRES_HOST,
                database=POSTGRES_DB,
                user=POSTGRES_USER,
                password=POSTGRES_PASSWORD
            )
            conn.close()
            logger.info("Connected to PostgreSQL!")
            return True
        except Exception as e:
            logger.info(f"Waiting for PostgreSQL... attempt {i+1}/30")
            time.sleep(2)
    return False


def wait_for_elasticsearch():
    """Wait for Elasticsearch to be ready"""
    logger.info(f"Connecting to Elasticsearch at {ES_HOST}...")
    for i in range(30):
        try:
            es = Elasticsearch([ES_HOST])
            if es.ping():
                logger.info("Connected to Elasticsearch!")
                return es
        except Exception as e:
            logger.info(f"Waiting for Elasticsearch... attempt {i+1}/30")
            time.sleep(2)
    return None


def init_kafka():
    """Initialize Kafka producer"""
    logger.info(f"Connecting to Kafka at {KAFKA_HOST}...")
    for i in range(30):
        try:
            producer = KafkaProducer(
                bootstrap_servers=KAFKA_HOST,
                value_serializer=lambda v: json.dumps(v).encode('utf-8')
            )
            logger.info("Connected to Kafka!")
            return producer
        except Exception as e:
            logger.info(f"Waiting for Kafka... attempt {i+1}/30")
            time.sleep(2)
    return None


def create_vehicles_index(es):
    """Create vehicles index with proper mapping if it doesn't exist"""
    mapping = {
        "settings": {
            "number_of_shards": 3,
            "number_of_replicas": 1,
            "analysis": {
                "analyzer": {
                    "vehicle_analyzer": {
                        "type": "custom",
                        "tokenizer": "standard",
                        "filter": ["lowercase", "asciifolding"]
                    }
                }
            }
        },
        "mappings": {
            "properties": {
                "vehicle_id": {"type": "keyword"},
                "make": {
                    "type": "text",
                    "analyzer": "vehicle_analyzer",
                    "fields": {"keyword": {"type": "keyword"}}
                },
                "model": {
                    "type": "text",
                    "analyzer": "vehicle_analyzer",
                    "fields": {"keyword": {"type": "keyword"}}
                },
                "year": {"type": "integer"},
                "price": {"type": "float"},
                "mileage": {"type": "integer"},
                "fuel_type": {"type": "keyword"},
                "transmission": {"type": "keyword"},
                "color": {"type": "keyword"},
                "city": {"type": "keyword"},
                "location": {"type": "geo_point"},
                "vin": {"type": "keyword"},
                "source": {"type": "keyword"},
                "available": {"type": "boolean"},
                "description": {"type": "text"},
                "features": {"type": "keyword"},
                "created_at": {"type": "date"},
                "updated_at": {"type": "date"},
                "synced_at": {"type": "date"}
            }
        }
    }
    
    if not es.indices.exists(index="vehicles"):
        es.indices.create(index="vehicles", body=mapping)
        logger.info("Created vehicles index in Elasticsearch")
    else:
        logger.info("Vehicles index already exists")


def get_unsynced_vehicles(conn, batch_size):
    """Get vehicles that haven't been synced to ES"""
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        cur.execute("""
            SELECT *
            FROM vehicles
            WHERE indexed_at IS NULL
               OR updated_at > indexed_at
            ORDER BY updated_at
            LIMIT %s
        """, (batch_size,))
        return cur.fetchall()


def mark_vehicles_synced(conn, vehicle_ids):
    """Mark vehicles as synced in PostgreSQL"""
    if not vehicle_ids:
        return
    
    with conn.cursor() as cur:
        cur.execute("""
            UPDATE vehicles
            SET indexed_at = NOW()
            WHERE vehicle_id = ANY(%s)
        """, (vehicle_ids,))
    conn.commit()


def vehicle_to_es_doc(vehicle):
    """Convert PostgreSQL row to Elasticsearch document"""
    doc = {
        "vehicle_id": vehicle['vehicle_id'],
        "make": vehicle['make'],
        "model": vehicle['model'],
        "year": vehicle['year'],
        "price": float(vehicle['price']),
        "mileage": vehicle['mileage'],
        "fuel_type": vehicle['fuel_type'],
        "transmission": vehicle['transmission'],
        "color": vehicle['color'],
        "city": vehicle['city'],
        "vin": vehicle.get('vin'),
        "source": vehicle['source'],
        "available": vehicle['available'],
        "description": vehicle['description'],
        "synced_at": datetime.utcnow().isoformat()
    }
    
    # Add geo_point if coordinates exist
    if vehicle.get('latitude') and vehicle.get('longitude'):
        doc["location"] = {
            "lat": float(vehicle['latitude']),
            "lon": float(vehicle['longitude'])
        }
    
    # Handle features (JSONB in PostgreSQL)
    if vehicle.get('features'):
        if isinstance(vehicle['features'], str):
            doc["features"] = json.loads(vehicle['features'])
        else:
            doc["features"] = vehicle['features']
    
    # Handle timestamps
    if vehicle.get('created_at'):
        doc["created_at"] = vehicle['created_at'].isoformat()
    if vehicle.get('updated_at'):
        doc["updated_at"] = vehicle['updated_at'].isoformat()
    
    return doc


def sync_to_elasticsearch(es, vehicles, kafka_producer):
    """Bulk sync vehicles to Elasticsearch"""
    if not vehicles:
        return 0
    
    actions = []
    for vehicle in vehicles:
        doc = vehicle_to_es_doc(vehicle)
        actions.append({
            "_index": "vehicles",
            "_id": vehicle['vehicle_id'],
            "_source": doc
        })
    
    # Bulk index
    success, failed = helpers.bulk(es, actions, raise_on_error=False)
    
    # Log sync event to Kafka
    if kafka_producer:
        sync_event = {
            "event_type": "data_sync",
            "timestamp": datetime.utcnow().isoformat() + "Z",
            "source": "postgresql",
            "target": "elasticsearch",
            "records_synced": success,
            "records_failed": len(failed) if failed else 0
        }
        kafka_producer.send('app-logs', sync_event)
    
    return success


def run_sync_loop(es, kafka_producer):
    """Main sync loop"""
    logger.info(f"Starting sync loop (interval: {SYNC_INTERVAL}s, batch: {BATCH_SIZE})")
    
    while True:
        try:
            # Connect to PostgreSQL
            conn = psycopg2.connect(
                host=POSTGRES_HOST,
                database=POSTGRES_DB,
                user=POSTGRES_USER,
                password=POSTGRES_PASSWORD
            )
            
            # Get unsynced vehicles
            vehicles = get_unsynced_vehicles(conn, BATCH_SIZE)
            
            if vehicles:
                logger.info(f"Found {len(vehicles)} vehicles to sync")
                
                # Sync to Elasticsearch
                synced = sync_to_elasticsearch(es, vehicles, kafka_producer)
                logger.info(f"Synced {synced} vehicles to Elasticsearch")
                
                # Mark as synced in PostgreSQL
                vehicle_ids = [v['vehicle_id'] for v in vehicles]
                mark_vehicles_synced(conn, vehicle_ids)
                logger.info(f"Marked {len(vehicle_ids)} vehicles as synced in PostgreSQL")
            else:
                logger.debug("No vehicles to sync")
            
            conn.close()
            
        except Exception as e:
            logger.error(f"Sync error: {e}")
        
        time.sleep(SYNC_INTERVAL)


def initial_full_sync(es, kafka_producer):
    """Do a full initial sync from PostgreSQL to Elasticsearch"""
    logger.info("Starting initial full sync...")
    
    conn = psycopg2.connect(
        host=POSTGRES_HOST,
        database=POSTGRES_DB,
        user=POSTGRES_USER,
        password=POSTGRES_PASSWORD
    )
    
    total_synced = 0
    
    while True:
        vehicles = get_unsynced_vehicles(conn, BATCH_SIZE)
        if not vehicles:
            break
        
        synced = sync_to_elasticsearch(es, vehicles, kafka_producer)
        vehicle_ids = [v['vehicle_id'] for v in vehicles]
        mark_vehicles_synced(conn, vehicle_ids)
        total_synced += synced
        logger.info(f"Initial sync progress: {total_synced} vehicles")
    
    conn.close()
    logger.info(f"Initial full sync complete: {total_synced} vehicles")
    return total_synced


def main():
    logger.info("="*60)
    logger.info("AUTO1 Data Sync Service")
    logger.info("PostgreSQL → Elasticsearch")
    logger.info("="*60)
    
    # Wait for dependencies
    if not wait_for_postgres():
        logger.error("Failed to connect to PostgreSQL")
        return
    
    es = wait_for_elasticsearch()
    if not es:
        logger.error("Failed to connect to Elasticsearch")
        return
    
    kafka_producer = init_kafka()
    
    # Create index if needed
    create_vehicles_index(es)
    
    # Do initial full sync
    initial_full_sync(es, kafka_producer)
    
    # Run continuous sync loop
    run_sync_loop(es, kafka_producer)


if __name__ == '__main__':
    main()
