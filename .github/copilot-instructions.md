# Copilot instructions for this repository

Purpose
- Help AI coding agents become productive quickly in the `auto1-lab` repo.

Big picture (high level)
- This repo simulates an AutoHero-like platform: frontend (static site), a Python-based Search API, Elasticsearch (3-node), Kafka, Logstash, Kibana, PostgreSQL, and a Data Sync service that keeps ES in sync from Postgres. See `docs/ARCHITECTURE.md` and `docker/docker-compose.yml` for the full topology.

Key services & where to look
- Search API (Python/Flask): `apps/search-api/app.py` and `apps/search-api/Dockerfile`. Important env vars: `ES_HOST`, `KAFKA_HOST`. ES index used: `vehicles`.
- Data Sync (Postgres → Elasticsearch): `docker/apps/data-sync/sync.py`. Uses `POSTGRES_*`, `ES_HOST`, `KAFKA_HOST`. Implements CQRS pattern: Postgres is the source-of-truth, ES is the read store.
- Frontend static site: `apps/frontend/index.html` and Nginx config at `nginx/default.conf`.
- Log generator: `docker/apps/log-generator/generator.py` (simulates traffic). Kafka topics used include `search-events` and `app-logs`.
- Infra: `docker/docker-compose.yml` defines the runnable local system. Kubernetes manifests live under `kubernetes/all-services.yaml`. Terraform is under `terraform/`.

How to run locally (developer workflow)
- Fastest (Docker Compose): from repo root run:
  - `docker compose -f docker/docker-compose.yml up --build`
  - or if you use classic compose: `docker-compose -f docker/docker-compose.yml up --build`
- Useful single-service flows:
  - Build search-api image: `docker build -t search-api ./apps/search-api`
  - Run only search-api against a running ES: `docker run --rm -p 8080:8080 -e ES_HOST=http://localhost:9200 search-api`
- Shell scripts in `docker/` (`start.sh`, `stop.sh`, `reset.sh`) are POSIX shell scripts; on Windows use WSL/Git Bash or run Docker Compose directly from PowerShell.

Patterns & conventions (repo-specific)
- Services use environment variables passed by Compose (no centralized config service). Typical names: `ES_HOST`, `KAFKA_HOST`, `POSTGRES_HOST`, `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`.
- Small Python services often install dependencies inline in Compose `command:` (e.g., `sh -c "pip install ... && python sync.py"`). When adding persistent dependencies, prefer editing the service's `Dockerfile` (e.g., `apps/search-api/Dockerfile`).
- Elasticsearch index mapping and seeding is implemented in code (see `create_vehicle_index()` and `seed_vehicles()` in `apps/search-api/app.py`). Avoid surprising mutations—update mappings carefully and prefer migrations for production-like data.

Integration points & external systems
- Elasticsearch: reachable inside compose as `http://es01:9200`. Index name: `vehicles`.
- Kafka: advertised internal listener at `kafka:29092`. Topics used by services: `search-events`, `app-logs`.
- PostgreSQL: schema/init script at `postgres/init.sql`.
- Logstash pipeline: `logstash/pipeline/auto1.conf`—used to forward logs into ES/Kibana.

Common tasks & examples (copy-paste friendly)
- Check service logs: `docker compose -f docker/docker-compose.yml logs -f search-api`
- Rebuild and restart one service: `docker compose -f docker/docker-compose.yml up --build --no-deps -d search-api`
- Add a new ES field: update mapping in `create_vehicle_index()` (in `apps/search-api/app.py`) and the sync transformation (`vehicle_to_es_doc()` in `docker/apps/data-sync/sync.py`).
- Inspect Kafka topics and messages using `kafkacat`/`kafka-console-consumer` pointed at `localhost:9092` (container mapping: `9092:9092` in compose).

Testing & CI notes
- There are no explicit unit tests found. CI-like artifacts exist (Jenkins in compose), and Kubernetes/Terraform manifests are provided for infra testing. If adding tests, keep them lightweight and local-first.

Safety & best-practices for AI edits
- Avoid changing `docker/docker-compose.yml` topology unless the change is constrained to a clear goal (e.g., increase memory for ES nodes). Infrastructure changes can be disruptive.
- Do not remove or silently change data seeding logic (`seed_vehicles()`), Postgres init (`postgres/init.sql`), or ES index names—these are relied upon by multiple services.
- When adding Python dependencies, prefer editing `Dockerfile` and testing full compose rather than only relying on inline `pip install` in `command:`.

Where to look next (proven helpful files)
- `docker/docker-compose.yml` — runnable system and service env vars
- `docs/ARCHITECTURE.md` — higher-level design rationale
- `apps/search-api/app.py` — ES usage, endpoints, index mapping
- `docker/apps/data-sync/sync.py` — Postgres→ES sync logic
- `nginx/default.conf`, `logstash/pipeline/auto1.conf`, `postgres/init.sql` — infra wiring

If something in this guide is unclear, tell me which area (architecture, run, integration, or patterns) and I will expand or adjust examples.
