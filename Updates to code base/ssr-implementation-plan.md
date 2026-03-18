# SSR Refactor: Automatic Content Propagation Without Rebuilds

## Background

The frontend uses SSG (`getStaticPaths` + `getStaticProps`) which bakes page routes and content at **Docker build time**. Two compounding bugs mean content changes never appear without a rebuild:

1. **Build-time data freeze** — page content and routes are frozen into the Docker image
2. **Docker hostname bug** — at runtime, the frontend container calls `http://localhost:3001` to reach the backend, but `localhost` inside a Docker container is the container itself. The backend is only reachable via the Docker internal hostname `http://backend:3001`. This silently fails, causing all server-side data fetches to return `null` at runtime.

## Solution

Replace `getStaticPaths` + `getStaticProps` with `getServerSideProps`. Every browser request will fetch fresh content directly from Payload. No rebuild is needed when:
- Content is edited on an existing page
- A new page is created using already-registered block types (Hero, TwoColumn, etc.)

A rebuild is only needed when a **new React component** is developed (new block type).

Add `PAYLOAD_INTERNAL_URL=http://backend:3001` as a runtime env var for the frontend container to fix the Docker hostname problem.

## Proposed Changes

---

### Frontend

#### [MODIFY] [[[...slug]].js](file:///home/ubuntu/Payload-NPRD/frontend/src/pages/%5B%5B...slug%5D%5D.js)

- Remove `getStaticPaths` entirely
- Replace `getStaticProps` with `getServerSideProps`
- Use `PAYLOAD_INTERNAL_URL` for server-side fetches (resolves inside Docker network)
- Fall back to `NEXT_PUBLIC_PAYLOAD_URL` for local dev (where Docker internal DNS doesn't apply)
- Return `{ notFound: true }` when a page slug doesn't exist — shows a proper Next.js 404 instead of the confusing "Could not load page data" message

---

### Docker / Scripts

#### [MODIFY] [docker-compose.yml](file:///home/ubuntu/Payload-NPRD/scripts/docker-compose.yml)

- Add `PAYLOAD_INTERNAL_URL: http://backend:3001` to the `frontend` service's `environment` block so the running container can resolve the backend via Docker's internal DNS

#### [MODIFY] [compose.frontend-image.yml](file:///home/ubuntu/Payload-NPRD/scripts/compose.frontend-image.yml)

- Add `environment` block with `PAYLOAD_INTERNAL_URL: http://backend:3001` (this file is used when running the pre-built image — it must also have the env var at runtime)

#### [MODIFY] [.env.example](file:///home/ubuntu/Payload-NPRD/scripts/.env.example)

- Document `PAYLOAD_INTERNAL_URL=http://backend:3001` with a clear comment

#### [MODIFY] [build-frontend-with-backend.sh](file:///home/ubuntu/Payload-NPRD/scripts/build-frontend-with-backend.sh)

- Remove the page-count check (no longer meaningful since `getStaticPaths` is removed — the build no longer needs pages to exist)
- Simplify: build just compiles React components; no data fetching at build time

---

### Documentation (Project Root)

#### [MODIFY] [isr-revalidation-guide.md](file:///home/ubuntu/Payload-NPRD/isr-revalidation-guide.md)

- Update to explain the new SSR architecture
- Clarify the rule: existing blocks = no rebuild; new block types = rebuild required

#### [MODIFY] [commands.md](file:///home/ubuntu/Payload-NPRD/commands.md)

- Update "When to rebuild" section: rebuilds are now only needed for new React block types, not content changes or new pages

---

## Verification Plan

### Automated (curl — run from the server)

```bash
# 1. Verify the about page now loads correctly
curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/about
# Expected: 200

# 2. Verify a non-existent slug returns 404 (not the broken "page not found" UI)
curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/this-slug-does-not-exist
# Expected: 404

# 3. Verify homepage still works
curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/
# Expected: 200 (if a page with slug `index` exists) or 404 (if not)
```

### Manual (Browser)

1. Navigate to `http://54.227.46.223:3000/about` — should render the "About Us" page with Hero block content, **without any rebuild**
2. Go to the Payload admin at `http://54.227.46.223:3001/admin` → Pages → About Us → change the Hero block title text → Save
3. Refresh `http://54.227.46.223:3000/about` — the new title should appear **immediately**, with no rebuild
4. Create a brand new page in Payload admin with any slug (e.g. `services`) using existing blocks → Navigate to `/services` → page should render immediately without a rebuild
