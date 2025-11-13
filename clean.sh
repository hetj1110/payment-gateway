#!/bin/bash
set -e

echo "🧩 Stopping and removing all containers..."
docker compose -f infra/docker-compose.yml down -v --remove-orphans || true

echo "🧹 Removing all Docker images..."
docker rmi -f $(docker images -aq) || true

echo "🗑️ Pruning system (dangling images, cache, volumes)..."
docker system prune -a --volumes -f

echo "📦 Pulling latest images..."
docker compose -f infra/docker-compose.yml pull

echo "🚀 Starting fresh containers..."
docker compose -f infra/docker-compose.yml up -d

echo "✅ Cleanup & rebuild complete!"
