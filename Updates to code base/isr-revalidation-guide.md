# Payload CMS → Next.js: Automatic Content Propagation

> How content changes in the Payload admin panel are reflected on the live frontend without a rebuild.

---

## ✅ Current Architecture: Server-Side Rendering (SSR)

The frontend uses `getServerSideProps` — every browser request fetches fresh content directly from Payload at runtime. No build is needed when:

- ✅ Editing text, images, or any content on an existing page
- ✅ Adding/removing blocks on an existing page (using existing block types)
- ✅ Creating a brand new page with any combination of existing blocks

A rebuild is **only** required when:

- 🔨 A **new React block component** is developed (e.g. a Contact Form that doesn't exist in the codebase yet)

---

## 🔧 The Docker Hostname Fix (Critical)

Two environment variables handle Payload URL resolution:

| Variable | When used | Value |
|---|---|---|
| `NEXT_PUBLIC_PAYLOAD_URL` | **Build time** + browser (client-side) | `http://localhost:3001` |
| `PAYLOAD_INTERNAL_URL` | **Runtime** server-side (inside Docker container) | `http://backend:3001` |

Why two URLs? Inside the running Docker container, `localhost` refers to the frontend container itself — not the backend. The backend is reachable only via Docker's internal network hostname `backend`. Using `localhost` at runtime caused all server-side data fetches to silently fail, showing "Page not found" for every page.

```
// frontend/src/pages/[[...slug]].js
const PAYLOAD_SERVER_URL =
    process.env.PAYLOAD_INTERNAL_URL ||      // ← runtime (Docker internal)
    process.env.NEXT_PUBLIC_PAYLOAD_URL ||   // ← local dev fallback
    'http://localhost:3001'                  // ← last resort
```

---

## 🔄 SSR Flow (How Every Page Request Works)

```
Browser → GET /about
    │
    ▼
Next.js server (frontend container)
    │
    ├─ getServerSideProps runs
    │   └─ fetch http://backend:3001/api/pages?where[slug][equals]=about
    │       │
    │       └─ Payload returns fresh page data from PostgreSQL
    │
    ├─ Page found? → render HTML with current content → send to browser
    └─ Page not found? → Next.js 404 page
```

---

## 📁 Environment Variables Reference

Set in `scripts/.env` (copy from `scripts/.env.example`):

```bash
# Baked into the frontend image at build time. Used by the browser to call the API.
NEXT_PUBLIC_PAYLOAD_URL=http://localhost:3001     # or http://<public-ip>:3001

# Injected at runtime by docker-compose. Used by getServerSideProps inside Docker.
# Must be the Docker service name — never localhost.
PAYLOAD_INTERNAL_URL=http://backend:3001
```

---

## 🚀 Production Checklist

- [ ] `NEXT_PUBLIC_PAYLOAD_URL` = public backend URL (e.g. `https://api.yoursite.com` or `http://<IP>:3001`)
- [ ] `PAYLOAD_INTERNAL_URL` = `http://backend:3001` (stays the same — it's an internal Docker alias)
- [ ] `REVALIDATION_SECRET` is set (both backend and frontend) — see On-Demand Revalidation section below
- [ ] Frontend container is in the same Docker network as the backend container (it is, via the `app` network)
- [ ] If using a CDN (Cloudflare, CloudFront), ensure SSR responses are not cached at the CDN layer — or configure cache-control headers appropriately

> [!WARNING]
> Do NOT put `PAYLOAD_INTERNAL_URL=http://localhost:3001` in production. Localhost inside a Docker container is the container itself, not the backend.

---

## ⚡ On-Demand Revalidation Hooks (Retained — Bonus Feature)

The Payload `afterChange` hooks added to `Pages` and `Header` globals are still active. In SSR mode they aren't strictly needed (every request is already fresh), but they remain useful if you ever switch back to ISR for performance reasons.

The revalidation API endpoint (`/api/revalidate`) also works as a useful **cache-buster webhook** if you add any caching layer in front of Next.js.

---

## 📋 When to Rebuild vs. When You Don't Need To

| Change | Rebuild needed? |
|---|---|
| Edit text/images on an existing page | ❌ No — refresh browser |
| Add a block to an existing page (existing block type) | ❌ No — refresh browser |
| Create a new page using existing blocks | ❌ No — navigate to the new URL |
| Change global header/nav in Payload admin | ❌ No — refresh browser |
| Add a new React block component to the codebase | ✅ Yes — `./scripts/rebuild.sh` |
| Change `next.config.mjs`, CSS, or any frontend source file | ✅ Yes — `./scripts/rebuild.sh` |
