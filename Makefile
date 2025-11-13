.PHONY: up down build-router build-connector run-router run-connector migrate clean reset-data logs ps status logs-on-error restart refresh images prune kafka-console help

# ---------------------------------------------
# ⚙️ Configuration Variables
# ---------------------------------------------
NETWORK=payment-gateway_default
PG_DSN=host=postgres user=postgres password=postgres dbname=payments_dev sslmode=disable
COMPOSE_FILE=docker compose -f infra/docker-compose.yml


# ---------------------------------------------
# 🚀 Stack Lifecycle Commands
# ---------------------------------------------

# Start all containers
up:
	@echo "🚀 Starting local Payment Gateway stack..."
	$(COMPOSE_FILE) up -d
	@echo "⏳ Waiting for containers to initialize..."
	sleep 8
	@echo "🔍 Checking container health..."
	@if $(COMPOSE_FILE) ps | grep -E 'Exit|unhealthy'; then \
		echo "\n❌ Some services failed to start properly! Fetching logs...\n"; \
		$(MAKE) logs-on-error; \
	else \
		echo "\n✅ All services are running healthy!"; \
		$(MAKE) status; \
	fi

# Stop and remove containers (with volumes)
down:
	@echo "🛑 Stopping and removing containers..."
	$(COMPOSE_FILE) down -v --remove-orphans

# Rebuild all services
build:
	@echo "🏗️ Building all images..."
	$(COMPOSE_FILE) build

# Rebuild all services without removing volumes
refresh:
	@echo "🔄 Refreshing all containers..."
	$(COMPOSE_FILE) down --remove-orphans
	$(COMPOSE_FILE) up -d
	sleep 5
	$(MAKE) status

# Restart everything cleanly (rebuild with no cache)
restart:
	@echo "♻️ Restarting stack gracefully..."
	$(COMPOSE_FILE) down --remove-orphans
	$(COMPOSE_FILE) build --no-cache
	$(COMPOSE_FILE) up -d
	@echo "⏳ Waiting for containers to restart..."
	sleep 5
	$(MAKE) status

# Wipe all data volumes and restart clean
reset-data:
	@echo "🗑️ Resetting all data volumes..."
	$(COMPOSE_FILE) down -v --remove-orphans
	docker volume prune -f
	$(COMPOSE_FILE) up -d
	sleep 5
	$(MAKE) status

# ---------------------------------------------
# 🧱 Service Builds and Manual Runs
# ---------------------------------------------

# Build individual service images
build-router:
	@echo "🏗️ Building router service image..."
	docker build -t pg-router ./services/router-service

build-connector:
	@echo "🏗️ Building connector mock service image..."
	docker build -t pg-connector ./services/connector-mock

# ---------------------------------------------
# 🛑 Stop individual service containers
# ---------------------------------------------

stop-router:
	@echo "🛑 Stopping router service container..."
	-docker stop pg-router:latest || echo "No running router container found"

stop-connector:
	@echo "🛑 Stopping connector service container..."
	-docker stop pg-connector:latest || echo "No running connector container found"

# ---------------------------------------------
# 🗑️ Remove individual service containers
# ---------------------------------------------

rm-router:
	@echo "🗑️ Removing router service container..."
	-docker rm pg-router:latest || echo "No router container to remove"
	-docker rmi pg-router:latest || echo "No router image to remove"

rm-connector:
	@echo "🗑️ Removing connector service container..."
	-docker rm pg-connector:latest || echo "No connector container to remove"
	-docker rmi pg-connector:latest || echo "No connector image to remove"

# ---------------------------------------------
# 🔄 Combined commands
# ---------------------------------------------

rebuild-router: stop-router rm-router build-router
	@echo "♻️ Router service rebuilt successfully"

rebuild-connector: stop-connector rm-connector build-connector
	@echo "♻️ Connector service rebuilt successfully"


# Run containers independently (for debugging)
# ▶️ Run router service (build if not exists)
run-router:
	@echo "▶️ Running router service container..."
	@if [ -z "$$(docker images -q pg-router 2>/dev/null)" ]; then \
		echo "⚠️ pg-router image not found. Building first..."; \
		$(MAKE) build-router; \
	fi
	docker run --rm --network $(NETWORK) -e PG_DSN="$(PG_DSN)" -p 8090:8090 pg-router

# ▶️ Run connector service (build if not exists)
run-connector:
	@echo "▶️ Running connector mock service container..."
	@if [ -z "$$(docker images -q pg-connector 2>/dev/null)" ]; then \
		echo "⚠️ pg-connector image not found. Building first..."; \
		$(MAKE) build-connector; \
	fi
	docker run --rm --network $(NETWORK) -e PG_DSN="$(PG_DSN)" pg-connector


# ---------------------------------------------
# 🧾 Database Utilities
# ---------------------------------------------

# Apply SQL migrations
migrate:
	@echo "📜 Waiting for Postgres to be ready..."
	@sleep 5 # wait for postgres to be ready
	@echo "📜 Applying SQL migration..."
	$(COMPOSE_FILE) exec -T postgres bash -c \
	"psql -U postgres -d payments_dev -f /db/migrations/001_create_payments.sql"
	@echo "✅ SQL migration applied"

# ---------------------------------------------
# 🧹 Logs & Cleanup
# ---------------------------------------------

# Show live logs
logs:
	@echo "🪵 Showing logs..."
	$(COMPOSE_FILE) logs -f

# Show logs only for failed/unhealthy containers
logs-on-error:
	@echo "📋 Showing last 30 log lines for failed containers...\n"
	@$(COMPOSE_FILE) ps --format json | jq -r '.[] | select(.State=="exited" or .Health=="unhealthy") | .Service' | while read svc; do \
		echo "🧱 Logs for $$svc:"; \
		$(COMPOSE_FILE) logs --tail=30 $$svc; \
		echo "\n--------------------------------------\n"; \
	done

# Remove stopped containers
clean:
	@echo "🧼 Removing stopped containers..."
	docker container prune -f

# Remove everything (containers, images, networks)
prune:
	@echo "🔥 Removing ALL stopped containers, networks, and dangling images..."
	docker system prune -a -f

# List Docker images
images:
	@echo "🖼️ Listing all pulled images..."
	docker images

# ---------------------------------------------
# 🔍 Status & Monitoring
# ---------------------------------------------

# List running containers
ps:
	$(COMPOSE_FILE) ps

# Show service health summary
status:
	@echo "🔎 Checking service status..."
	@$(COMPOSE_FILE) ps
	@echo "\n🟢 Verifying key ports:"
	@echo "Postgres: " && nc -z localhost 5432 && echo "✅ Up" || echo "❌ Down"
	@echo "Redis: " && nc -z localhost 6379 && echo "✅ Up" || echo "❌ Down"
	@echo "Redpanda: " && nc -z localhost 9092 && echo "✅ Up" || echo "❌ Down"
	@echo "MinIO: " && nc -z localhost 9000 && echo "✅ Up" || echo "❌ Down"
	@echo "Adminer: " && nc -z localhost 8080 && echo "✅ Up" || echo "❌ Down"
	@echo "pgAdmin: " && nc -z localhost 5050 && echo "✅ Up" || echo "❌ Down"
	@echo "Redpanda Console: " && nc -z localhost 8081 && echo "✅ Up" || echo "❌ Down"
	@echo "Router: " && nc -z localhost 8090 && echo "✅ Up" || echo "❌ Down"
	@echo "Connector: " && nc -z localhost 8090 && echo "✅ Up" || echo "❌ Down"
	@echo "\n✅ Status check complete."

# ---------------------------------------------
# 🧭 Kafka / Redpanda Console
# ---------------------------------------------

kafka-console:
	@echo "💻 Opening Redpanda Console (Kafka UI)..."
	@if command -v xdg-open >/dev/null 2>&1; then \
		xdg-open http://localhost:8080; \
	elif command -v open >/dev/null 2>&1; then \
		open http://localhost:8080; \
	else \
		echo "Please open http://localhost:8080 manually in your browser."; \
	fi

# ---------------------------------------------
# 🆘 Help Section
# ---------------------------------------------

help:
	@echo "🧭 Available commands:"
	@echo ""
	@echo "🚀 Stack Management:"
	@echo "  make up              - Start all containers"
	@echo "  make down            - Stop and remove containers (with volumes)"
	@echo "  make restart         - Restart the environment with rebuild"
	@echo "  make refresh         - Restart containers without rebuild"
	@echo "  make reset-data      - Reset all data volumes and restart clean"
	@echo ""
	@echo "🏗️  Service Management:"
	@echo "  make build           		- Build all service images"
	@echo "  make build-router    		- Build only router image"
	@echo "  make build-connector 		- Build only connector mock image"
	@echo "  make run-router      		- Run router manually (standalone)"
	@echo "  make run-connector   		- Run connector manually (standalone)"
	@echo "  make stop-router     		- Stop router service container"
	@echo "  make stop-connector  		- Stop connector service container"
	@echo "  make rm-router          	- Remove router service container"
	@echo "  make rm-connector       	- Remove connector service container"
	@echo "  make rebuild-router     	- Stop, remove, and rebuild router service"
	@echo "  make rebuild-connector  	- Stop, remove, and rebuild connector service"
	@echo ""
	@echo "🧾 Database Utilities:"
	@echo "  make migrate         - Apply SQL migrations"
	@echo ""
	@echo "📊 Monitoring & Debugging:"
	@echo "  make ps              - List running containers"
	@echo "  make status          - Check service health and key ports"
	@echo "  make logs            - Tail logs for all services"
	@echo "  make logs-on-error   - Show last logs for unhealthy containers"
	@echo ""
	@echo "🧹 Cleanup & System Maintenance:"
	@echo "  make images          - List all pulled Docker images"
	@echo "  make clean           - Remove stopped containers"
	@echo "  make prune           - Remove all unused containers, networks, images"
	@echo ""
	@echo "🧭 Kafka / UI Tools:"
	@echo "  make kafka-console   - Open Redpanda Console in browser"
	@echo ""
	@echo "✅ Use 'make <command>' to run any of the above."
