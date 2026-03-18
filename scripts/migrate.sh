#!/usr/bin/env bash
# Run Payload migrations in a Node 20 container (no host Node/pnpm needed; avoids Node 18 "File is not defined").
# Run from repo root. Uses scripts/.env.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "Running Payload migrations (in Docker, Node 20)..."
docker compose -f scripts/docker-compose.yml --env-file scripts/.env --profile tools run --rm migrate

echo "Migrations done."