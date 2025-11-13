# Payment Gateway Local Development

This repository contains a local development setup for a Payment Gateway system.
It includes core services, supporting infrastructure, and tooling for testing, development, and learning.

---

## Project Structure

```
.
├── Makefile                  # CLI helper commands for build, up, down, logs, etc.
├── README.md                 # This documentation
├── clean.sh                  # Script to cleanup containers, images, volumes
├── infra/
│   └── docker-compose.yml        # Local stack (Postgres, Redis, Redpanda, MinIO, Adminer)
├── ops/
│   └── k6-scripts/
│   └── monitoring/
├── db/
│   └── migrations/
│       └── 001_create_payments.sql  # Database schema
└── services/
    ├── connector-mock/       # Mock downstream connector service (Go)
    │   ├── Dockerfile
    │   ├── go.mod
    │   └── main.go
    └── router-service/       # Core router / gateway service (Go)
        ├── Dockerfile
        ├── go.mod
        └── main.go
```

---

## Services Overview

| Component         | Tech        | Purpose                                                                 |
|-------------------|-------------|-------------------------------------------------------------------------|
| Router Service    | Go          | Routes requests, publishes events to Kafka, stores transactions in Postgres |
| Connector Mock    | Go          | Simulates downstream payment APIs for testing |
| Postgres          | Docker v17  | Stores transaction and user data |
| Redis             | Docker 7.4  | Caching & async queues |
| Redpanda (Kafka)  | Docker      | Event streaming for payments |
| Redpanda Console  | Docker      | Dashboard to monitor Kafka topics & messages |
| MinIO             | Docker      | Local S3-compatible storage for uploads |
| Adminer           | Docker      | Web GUI for Postgres database |

---

## Prerequisites

- Docker & docker compose -f infra/docker-compose.yml v2+
- Make (optional but recommended)
- (Optional) Go 1.21+ if you want to run services directly

---

## Local Development Setup

### 1. Clone the repository

```bash
git clone <your_repo_url>
cd <your_repo_name>
```

### 2. Start the stack

```bash
make up
```

Or directly:

```bash
docker compose -f infra/docker-compose.yml up -d
```

This will start:

- Postgres 17 (5432)
- Redis 7.4 (6379)
- Redpanda (Kafka) (9092)
- Redpanda Console (8081)
- MinIO (9000 / console 9001)
- Adminer (8080)

### 3. Verify services

| Service          | URL                      | Credentials              |
|------------------|--------------------------|--------------------------|
| Adminer          | <http://localhost:8080>    | postgres / postgres      |
| Redpanda Console | <http://localhost:8081>    | (no auth)                |
| MinIO Console    | <http://localhost:9001>    | minioadmin / minioadmin  |
| Postgres         | localhost:5432           | DB: payments_dev         |
| Redis            | localhost:6379           | —                        |

### 4. Build Go services

```bash
make build-router
make build-connector
```

### 5. Run services

```bash
make run-router
make run-connector
```

Services will connect automatically to your Docker network.

### 6. Apply database migrations

```bash
make migrate
```

This runs `db/migrations/001_create_payments.sql` in Postgres.

### 7. Kafka / Redpanda Console

```bash
make kafka-console
```

Opens the Kafka UI in your default browser.

### 8. Logs & status

- **Show all logs:**

  ```bash
  make logs
  ```

- **Show container status:**

  ```bash
  make ps
  make status
  ```

- **Show logs only for failed containers:**

  ```bash
  make logs-on-error
  ```

### 9. Clean up

- **Stop everything:**

  ```bash
  make down
  ```

- **Full cleanup (containers, images, volumes):**

  ```bash
  ./clean.sh
  ```

- **Remove all stopped containers only:**

  ```bash
  make clean
  ```

- **Remove everything (⚠️ use carefully):**

  ```bash
  make prune
  ```

---

## Makefile Helpers

You can run:

- `make up` - Start all containers
- `make down` - Stop all containers
- `make restart` - Rebuild & restart
- `make refresh` - Restart without rebuild
- `make build` - Build all service images
- `make build-router` - Build router image only
- `make build-connector` - Build connector image only
- `make run-router` - Run router manually
- `make run-connector` - Run connector manually
- `make migrate` - Apply migrations
- `make logs` - View all logs
- `make ps` - Show container status
- `make images` - List all Docker images
- `make kafka-console` - Open Redpanda Kafka console in browser

---

## Next Steps

1. Wire router-service → Postgres & Redis → Redpanda
2. Test event flow with connector-mock
3. Gradually add Rails frontend or admin interface
4. Layer in additional microservices for payments, wallets, FX, etc.

---

Happy coding! 🚀
