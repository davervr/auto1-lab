#!/usr/bin/env python3
"""
Log Generator - Simulates production traffic for AUTO1 lab
Generates:
- Application logs (INFO, WARN, ERROR)
- Search events (user searches)
- Vehicle events (views, inquiries)
"""

import json
import random
import time
import os
from datetime import datetime
from kafka import KafkaProducer
from kafka.errors import NoBrokersAvailable

KAFKA_HOST = os.getenv('KAFKA_HOST', 'kafka:29092')

# Services that generate logs
SERVICES = [
    'search-api', 'vehicle-service', 'user-service', 
    'pricing-service', 'order-service', 'payment-service',
    'notification-service', 'inventory-service'
]

# Log messages by level
LOG_MESSAGES = {
    'INFO': [
        'Request processed successfully',
        'User session started',
        'Cache hit for query',
        'Vehicle data retrieved',
        'Search completed',
        'API response sent',
        'Database query executed',
        'Authentication successful',
    ],
    'WARN': [
        'High latency detected',
        'Cache miss, querying database',
        'Retry attempt for external service',
        'Rate limit approaching',
        'Slow query detected',
        'Connection pool near capacity',
    ],
    'ERROR': [
        'Database connection timeout',
        'External service unavailable',
        'Invalid request payload',
        'Authentication failed',
        'Rate limit exceeded',
        'Elasticsearch bulk rejection',
    ]
}

# Search queries users might make
SEARCH_QUERIES = [
    'BMW', 'Audi A4', 'Mercedes', 'VW Golf', 'Porsche 911',
    'SUV under 30000', 'automatic Berlin', 'diesel Hamburg',
    'electric car', 'family car', 'sports car Munich',
    'cheap BMW', 'new Audi', 'Toyota hybrid'
]

# Cities users search from
USER_CITIES = ['Berlin', 'Munich', 'Hamburg', 'Frankfurt', 'Cologne', 'Stuttgart']

def wait_for_kafka():
    """Wait for Kafka to be available"""
    print(f"Connecting to Kafka at {KAFKA_HOST}...")
    for i in range(30):
        try:
            producer = KafkaProducer(
                bootstrap_servers=KAFKA_HOST,
                value_serializer=lambda v: json.dumps(v).encode('utf-8')
            )
            print("Connected to Kafka!")
            return producer
        except NoBrokersAvailable:
            print(f"Waiting for Kafka... attempt {i+1}/30")
            time.sleep(2)
    raise Exception("Could not connect to Kafka")


def generate_app_log():
    """Generate an application log event"""
    # Weight towards INFO logs (realistic distribution)
    level = random.choices(
        ['INFO', 'WARN', 'ERROR'],
        weights=[85, 10, 5]
    )[0]
    
    return {
        'timestamp': datetime.utcnow().isoformat() + 'Z',
        'level': level,
        'service': random.choice(SERVICES),
        'message': random.choice(LOG_MESSAGES[level]),
        'trace_id': f"trace-{random.randint(100000, 999999)}",
        'span_id': f"span-{random.randint(1000, 9999)}",
        'duration_ms': random.randint(5, 500) if level == 'INFO' else random.randint(500, 5000),
        'host': f"pod-{random.choice(SERVICES)}-{random.randint(1, 5)}",
        'environment': 'production',
        'version': '1.2.3'
    }


def generate_search_event():
    """Generate a search analytics event"""
    query = random.choice(SEARCH_QUERIES)
    
    return {
        'event_type': 'search',
        'timestamp': datetime.utcnow().isoformat() + 'Z',
        'query': query,
        'filters': {
            'make': random.choice(['BMW', 'Audi', 'Mercedes', 'VW', None, None]),
            'city': random.choice(USER_CITIES + [None, None]),
            'max_price': random.choice([30000, 50000, 80000, None, None]),
            'fuel_type': random.choice(['Petrol', 'Diesel', 'Electric', None, None])
        },
        'results_count': random.randint(0, 150),
        'latency_ms': random.randint(15, 200),
        'user_city': random.choice(USER_CITIES),
        'session_id': f"sess-{random.randint(100000, 999999)}",
        'user_agent': random.choice([
            'Mozilla/5.0 (iPhone; CPU iPhone OS 16_0)',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
            'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15)',
            'Mozilla/5.0 (Linux; Android 13)'
        ]),
        'clicked_results': random.randint(0, 5),
        'page_number': random.randint(1, 3)
    }


def generate_vehicle_event():
    """Generate a vehicle interaction event"""
    event_type = random.choice(['view', 'view', 'view', 'inquiry', 'favorite', 'share'])
    
    return {
        'event_type': event_type,
        'timestamp': datetime.utcnow().isoformat() + 'Z',
        'vehicle_id': f"V{random.randint(100000, 100500)}",
        'make': random.choice(['BMW', 'Audi', 'Mercedes-Benz', 'VW', 'Porsche', 'Toyota']),
        'model': random.choice(['320i', 'A4', 'C-Class', 'Golf', '911', 'Camry']),
        'price': random.randint(15000, 80000),
        'user_city': random.choice(USER_CITIES),
        'session_id': f"sess-{random.randint(100000, 999999)}",
        'referrer': random.choice(['search', 'homepage', 'email', 'direct', 'social']),
        'time_on_page_seconds': random.randint(10, 300) if event_type == 'view' else None
    }


def main():
    producer = wait_for_kafka()
    
    print("Starting log generation...")
    event_count = 0
    
    while True:
        try:
            # Generate batch of logs (simulate burst traffic)
            batch_size = random.randint(5, 20)
            
            for _ in range(batch_size):
                # App logs (most frequent)
                log = generate_app_log()
                producer.send('app-logs', log)
                event_count += 1
            
            # Search events (every few seconds)
            if random.random() < 0.3:
                search = generate_search_event()
                producer.send('search-events', search)
                event_count += 1
            
            # Vehicle events
            if random.random() < 0.2:
                vehicle = generate_vehicle_event()
                producer.send('vehicle-events', vehicle)
                event_count += 1
            
            producer.flush()
            
            if event_count % 100 == 0:
                print(f"Generated {event_count} events")
            
            # Random delay between batches (simulate real traffic patterns)
            time.sleep(random.uniform(0.5, 2.0))
            
        except KeyboardInterrupt:
            print("Stopping...")
            break
        except Exception as e:
            print(f"Error: {e}")
            time.sleep(5)
    
    producer.close()
    print(f"Total events generated: {event_count}")


if __name__ == '__main__':
    main()
