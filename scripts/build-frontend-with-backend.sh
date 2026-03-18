#!/usr/bin/env bash
# Build the frontend Docker image.
# Run from repo root. Postgres + backend should be up first.
#
# With SSR (getServerSideProps), the build only COMPILES React components.
# Payload data is fetched at request time — not at build time.
# You only need to rebuild when a new React block component is added to the code.
# Content changes and new pages (using existing blocks) appear immediately without rebuilding.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "Ensuring backend is up..."
docker compose -f scripts/docker-compose.yml --env-file scripts/.env up -d backend

echo "Waiting for backend at http://localhost:3001..."
for i in {1..60}; do
  if curl -s -o /dev/null -w "%{http_code}" http://localhost:3001/api 2>/dev/null | grep -qE '^[0-9]+$'; then
    echo "Backend is up."
    break
  fi
  if [ "$i" -eq 60 ]; then
    echo "Backend did not become ready. Check: ./scripts/compose.sh logs backend"
    exit 1
  fi
  sleep 2
done

echo "Building frontend image (no cache)..."
set -a; source scripts/.env; set +a
docker build --no-cache --network host -f scripts/frontend.Dockerfile -t payload-frontend . \
  --build-arg NEXT_PUBLIC_PAYLOAD_URL="${NEXT_PUBLIC_PAYLOAD_URL:-http://localhost:3001}"

echo "Done. Restart frontend with the new image:"
echo "  ./scripts/compose.sh -f scripts/compose.frontend-image.yml up -d --force-recreate frontend"
