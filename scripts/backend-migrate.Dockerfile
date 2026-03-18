# Run Payload migrations in Node 20 (avoids host Node/undici issues). Build context: repo root.
FROM node:20-alpine
RUN apk add --no-cache libc6-compat
WORKDIR /app
COPY backend/package.json backend/pnpm-lock.yaml ./
RUN corepack enable pnpm && pnpm install --no-frozen-lockfile
COPY backend/ .
CMD ["sh", "-c", "pnpm payload migrate:create 2>/dev/null || true; pnpm payload migrate"]
