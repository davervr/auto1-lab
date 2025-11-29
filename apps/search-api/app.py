#!/usr/bin/env python3
"""
AUTO1 Vehicle Search API
Simulates the AutoHero/wirkaufendeinauto search backend

This is what runs at AUTO1:
- User searches "BMW under €30,000 near Berlin"
- This API queries Elasticsearch
- Returns matching vehicles
"""

from flask import Flask, request, jsonify, render_template_string
from flask_cors import CORS
from elasticsearch import Elasticsearch
from kafka import KafkaProducer
import json
import time
import os
import logging
from datetime import datetime
import random

# Configuration
ES_HOST = os.getenv('ES_HOST', 'http://elasticsearch:9200')
KAFKA_HOST = os.getenv('KAFKA_HOST', 'kafka:9092')

# Setup logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)

# Elasticsearch client
es = None
kafka_producer = None

def init_elasticsearch():
    """Initialize ES connection with retry"""
    global es
    for i in range(30):
        try:
            es = Elasticsearch([ES_HOST])
            if es.ping():
                logger.info(f"Connected to Elasticsearch at {ES_HOST}")
                return True
        except Exception as e:
            logger.info(f"Waiting for ES... attempt {i+1}/30")
            time.sleep(2)
    return False

def init_kafka():
    """Initialize Kafka producer with retry"""
    global kafka_producer
    for i in range(30):
        try:
            kafka_producer = KafkaProducer(
                bootstrap_servers=KAFKA_HOST,
                value_serializer=lambda v: json.dumps(v).encode('utf-8')
            )
            logger.info(f"Connected to Kafka at {KAFKA_HOST}")
            return True
        except Exception as e:
            logger.info(f"Waiting for Kafka... attempt {i+1}/30")
            time.sleep(2)
    return False

def create_vehicle_index():
    """Create vehicles index with proper mapping"""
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
                "features": {"type": "keyword"},
                "description": {"type": "text"},
                "image_url": {"type": "keyword"},
                "source": {"type": "keyword"},
                "available": {"type": "boolean"},
                "created_at": {"type": "date"},
                "updated_at": {"type": "date"}
            }
        }
    }
    
    if not es.indices.exists(index="vehicles"):
        es.indices.create(index="vehicles", body=mapping)
        logger.info("Created vehicles index")
        seed_vehicles()

def seed_vehicles():
    """Seed initial vehicle data"""
    makes_models = {
        'BMW': ['320i', '330i', '520d', 'X3', 'X5', 'M3', '118i', 'X1'],
        'Audi': ['A3', 'A4', 'A6', 'Q3', 'Q5', 'Q7', 'TT', 'e-tron'],
        'Mercedes-Benz': ['A-Class', 'C-Class', 'E-Class', 'GLC', 'GLE', 'CLA'],
        'Volkswagen': ['Golf', 'Passat', 'Tiguan', 'Polo', 'ID.4', 'T-Roc'],
        'Porsche': ['911', 'Cayenne', 'Macan', 'Taycan', 'Panamera'],
        'Toyota': ['Corolla', 'Camry', 'RAV4', 'Yaris', 'C-HR'],
        'Ford': ['Focus', 'Fiesta', 'Kuga', 'Puma', 'Mustang'],
    }
    
    cities = [
        {'name': 'Berlin', 'lat': 52.520, 'lon': 13.405},
        {'name': 'Munich', 'lat': 48.137, 'lon': 11.576},
        {'name': 'Hamburg', 'lat': 53.551, 'lon': 9.993},
        {'name': 'Frankfurt', 'lat': 50.110, 'lon': 8.682},
        {'name': 'Cologne', 'lat': 50.937, 'lon': 6.960},
        {'name': 'Stuttgart', 'lat': 48.775, 'lon': 9.182},
        {'name': 'Düsseldorf', 'lat': 51.227, 'lon': 6.773},
    ]
    
    colors = ['Black', 'White', 'Silver', 'Grey', 'Blue', 'Red']
    fuel_types = ['Petrol', 'Diesel', 'Hybrid', 'Electric']
    transmissions = ['Manual', 'Automatic']
    features = ['Navigation', 'Leather', 'Sunroof', 'Parking Sensors', 
                'Bluetooth', 'Heated Seats', 'LED Lights', 'Cruise Control']
    
    vehicles = []
    for i in range(500):  # Create 500 vehicles
        make = random.choice(list(makes_models.keys()))
        model = random.choice(makes_models[make])
        city = random.choice(cities)
        year = random.randint(2016, 2024)
        
        # Price based on make and age
        base_prices = {'Porsche': 65000, 'BMW': 32000, 'Mercedes-Benz': 35000, 
                       'Audi': 30000, 'Volkswagen': 22000, 'Toyota': 24000, 'Ford': 20000}
        base = base_prices.get(make, 25000)
        age_factor = 1 - ((2024 - year) * 0.07)
        price = int(base * age_factor * random.uniform(0.85, 1.15))
        
        mileage = (2024 - year) * random.randint(8000, 20000)
        
        vehicle = {
            "vehicle_id": f"V{100000 + i}",
            "make": make,
            "model": model,
            "year": year,
            "price": price,
            "mileage": mileage,
            "fuel_type": random.choice(fuel_types),
            "transmission": random.choice(transmissions),
            "color": random.choice(colors),
            "city": city['name'],
            "location": {"lat": city['lat'], "lon": city['lon']},
            "features": random.sample(features, k=random.randint(3, 6)),
            "description": f"Well-maintained {year} {make} {model}. Full service history.",
            "image_url": f"/static/car-{random.randint(1, 10)}.jpg",
            "source": random.choice(['mobile.de', 'autoscout24', 'auto1.com']),
            "available": True,
            "created_at": datetime.utcnow().isoformat(),
            "updated_at": datetime.utcnow().isoformat()
        }
        vehicles.append(vehicle)
    
    # Bulk index
    actions = []
    for v in vehicles:
        actions.append({"index": {"_index": "vehicles", "_id": v["vehicle_id"]}})
        actions.append(v)
    
    es.bulk(body=actions, refresh=True)
    logger.info(f"Seeded {len(vehicles)} vehicles")

def log_search_event(query, filters, results_count, latency_ms, user_ip):
    """Log search event to Kafka for analytics"""
    if kafka_producer:
        event = {
            "event_type": "search",
            "timestamp": datetime.utcnow().isoformat() + "Z",
            "query": query,
            "filters": filters,
            "results_count": results_count,
            "latency_ms": latency_ms,
            "user_ip": user_ip,
            "session_id": f"sess-{random.randint(10000, 99999)}"
        }
        kafka_producer.send('search-events', event)

def log_app_event(level, message, extra=None):
    """Log application event to Kafka"""
    if kafka_producer:
        event = {
            "timestamp": datetime.utcnow().isoformat() + "Z",
            "level": level,
            "service": "vehicle-search-api",
            "message": message,
            "host": os.getenv('HOSTNAME', 'search-api')
        }
        if extra:
            event.update(extra)
        kafka_producer.send('app-logs', event)


# =============================================================================
# API ENDPOINTS
# =============================================================================

@app.route('/api/search', methods=['GET', 'POST'])
def search_vehicles():
    """
    Main search endpoint - this is what powers AutoHero search
    
    Query params:
    - q: text search (make, model)
    - make: filter by make
    - min_price, max_price: price range
    - min_year, max_year: year range
    - city: filter by city
    - fuel_type: Petrol, Diesel, etc.
    - sort: price_asc, price_desc, year_desc, mileage_asc
    """
    start_time = time.time()
    
    # Parse parameters
    if request.method == 'POST':
        params = request.json or {}
    else:
        params = request.args.to_dict()
    
    query_text = params.get('q', '')
    make = params.get('make', '')
    min_price = params.get('min_price', type=int)
    max_price = params.get('max_price', type=int)
    min_year = params.get('min_year', type=int)
    max_year = params.get('max_year', type=int)
    max_mileage = params.get('max_mileage', type=int)
    city = params.get('city', '')
    fuel_type = params.get('fuel_type', '')
    sort = params.get('sort', 'relevance')
    page = int(params.get('page', 1))
    size = min(int(params.get('size', 20)), 100)
    
    # Build ES query
    must_clauses = []
    filter_clauses = [{"term": {"available": True}}]
    
    # Text search
    if query_text:
        must_clauses.append({
            "multi_match": {
                "query": query_text,
                "fields": ["make^3", "model^3", "description"],
                "fuzziness": "AUTO"
            }
        })
    
    # Filters
    if make:
        filter_clauses.append({"term": {"make.keyword": make}})
    
    if city:
        filter_clauses.append({"term": {"city": city}})
    
    if fuel_type:
        filter_clauses.append({"term": {"fuel_type": fuel_type}})
    
    if min_price or max_price:
        price_range = {}
        if min_price:
            price_range["gte"] = min_price
        if max_price:
            price_range["lte"] = max_price
        filter_clauses.append({"range": {"price": price_range}})
    
    if min_year or max_year:
        year_range = {}
        if min_year:
            year_range["gte"] = min_year
        if max_year:
            year_range["lte"] = max_year
        filter_clauses.append({"range": {"year": year_range}})
    
    if max_mileage:
        filter_clauses.append({"range": {"mileage": {"lte": max_mileage}}})
    
    # Build final query
    es_query = {
        "bool": {
            "filter": filter_clauses
        }
    }
    
    if must_clauses:
        es_query["bool"]["must"] = must_clauses
    
    # Sorting
    sort_options = {
        "price_asc": [{"price": "asc"}],
        "price_desc": [{"price": "desc"}],
        "year_desc": [{"year": "desc"}],
        "mileage_asc": [{"mileage": "asc"}],
        "relevance": [{"_score": "desc"}, {"created_at": "desc"}]
    }
    
    # Execute search
    try:
        response = es.search(
            index="vehicles",
            body={
                "query": es_query,
                "sort": sort_options.get(sort, sort_options["relevance"]),
                "from": (page - 1) * size,
                "size": size,
                "aggs": {
                    "makes": {"terms": {"field": "make.keyword", "size": 20}},
                    "cities": {"terms": {"field": "city", "size": 20}},
                    "fuel_types": {"terms": {"field": "fuel_type", "size": 10}},
                    "price_stats": {"stats": {"field": "price"}},
                    "year_stats": {"stats": {"field": "year"}}
                }
            }
        )
        
        latency_ms = int((time.time() - start_time) * 1000)
        
        # Format response
        hits = response['hits']
        vehicles = [hit['_source'] for hit in hits['hits']]
        
        result = {
            "success": True,
            "total": hits['total']['value'],
            "page": page,
            "size": size,
            "pages": (hits['total']['value'] + size - 1) // size,
            "latency_ms": latency_ms,
            "vehicles": vehicles,
            "aggregations": {
                "makes": [{"name": b["key"], "count": b["doc_count"]} 
                          for b in response['aggregations']['makes']['buckets']],
                "cities": [{"name": b["key"], "count": b["doc_count"]} 
                           for b in response['aggregations']['cities']['buckets']],
                "fuel_types": [{"name": b["key"], "count": b["doc_count"]} 
                               for b in response['aggregations']['fuel_types']['buckets']],
                "price_range": {
                    "min": response['aggregations']['price_stats']['min'],
                    "max": response['aggregations']['price_stats']['max'],
                    "avg": response['aggregations']['price_stats']['avg']
                }
            }
        }
        
        # Log search event
        log_search_event(
            query=query_text,
            filters={"make": make, "city": city, "price": f"{min_price}-{max_price}"},
            results_count=hits['total']['value'],
            latency_ms=latency_ms,
            user_ip=request.remote_addr
        )
        
        log_app_event("INFO", f"Search completed: '{query_text}' - {hits['total']['value']} results in {latency_ms}ms")
        
        return jsonify(result)
        
    except Exception as e:
        log_app_event("ERROR", f"Search failed: {str(e)}")
        return jsonify({"success": False, "error": str(e)}), 500


@app.route('/api/vehicle/<vehicle_id>')
def get_vehicle(vehicle_id):
    """Get single vehicle details"""
    try:
        response = es.get(index="vehicles", id=vehicle_id)
        log_app_event("INFO", f"Vehicle view: {vehicle_id}")
        return jsonify({"success": True, "vehicle": response['_source']})
    except Exception as e:
        return jsonify({"success": False, "error": "Vehicle not found"}), 404


@app.route('/api/makes')
def get_makes():
    """Get all available makes"""
    response = es.search(
        index="vehicles",
        body={
            "size": 0,
            "aggs": {
                "makes": {"terms": {"field": "make.keyword", "size": 50}}
            }
        }
    )
    makes = [b["key"] for b in response['aggregations']['makes']['buckets']]
    return jsonify({"makes": makes})


@app.route('/api/cities')
def get_cities():
    """Get all available cities"""
    response = es.search(
        index="vehicles",
        body={
            "size": 0,
            "aggs": {
                "cities": {"terms": {"field": "city", "size": 50}}
            }
        }
    )
    cities = [b["key"] for b in response['aggregations']['cities']['buckets']]
    return jsonify({"cities": cities})


@app.route('/api/stats')
def get_stats():
    """Get platform statistics"""
    response = es.search(
        index="vehicles",
        body={
            "size": 0,
            "query": {"term": {"available": True}},
            "aggs": {
                "total_value": {"sum": {"field": "price"}},
                "avg_price": {"avg": {"field": "price"}},
                "avg_mileage": {"avg": {"field": "mileage"}}
            }
        }
    )
    
    return jsonify({
        "total_vehicles": response['hits']['total']['value'],
        "total_value": response['aggregations']['total_value']['value'],
        "avg_price": response['aggregations']['avg_price']['value'],
        "avg_mileage": response['aggregations']['avg_mileage']['value']
    })


@app.route('/health')
def health():
    """Health check endpoint"""
    es_healthy = es.ping() if es else False
    return jsonify({
        "status": "healthy" if es_healthy else "degraded",
        "elasticsearch": "connected" if es_healthy else "disconnected",
        "kafka": "connected" if kafka_producer else "disconnected"
    })


@app.route('/')
def index():
    """Redirect to frontend or show API info"""
    return jsonify({
        "service": "AUTO1 Vehicle Search API",
        "version": "1.0.0",
        "endpoints": {
            "search": "/api/search?q=BMW&city=Berlin&max_price=30000",
            "vehicle": "/api/vehicle/{id}",
            "makes": "/api/makes",
            "cities": "/api/cities",
            "stats": "/api/stats",
            "health": "/health"
        }
    })


# =============================================================================
# MAIN
# =============================================================================

if __name__ == '__main__':
    logger.info("Starting AUTO1 Vehicle Search API")
    
    # Initialize connections
    if not init_elasticsearch():
        logger.error("Failed to connect to Elasticsearch")
    else:
        create_vehicle_index()
    
    init_kafka()
    
    # Start server
    app.run(host='0.0.0.0', port=8080, debug=False)
