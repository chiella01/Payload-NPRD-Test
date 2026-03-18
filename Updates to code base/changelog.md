# Changelog: SSR Refactor & Real-time Content Fixes

This document summarizes the bugs identified and the architectural changes made to enable automatic content propagation from Payload CMS to the Next.js frontend without requiring Docker rebuilds.

## 🐛 Identified Bugs

### 1. The SSG "Freeze" (Static Snapshotting)
The frontend was using `getStaticPaths` and `getStaticProps` (SSG). This captured a snapshot of all page routes and data at **Docker build time**.
- **Impact:** Any new pages created in Payload Admin after the image was built would return a 404/Null error. Any content changes required a full `./scripts/rebuild.sh` to appear.

### 2. The ISR Placement Bug
The code attempted to use Incremental Static Regeneration (ISR) by returning a `revalidate` property. However, it was nested inside the `props` object.
- **Impact:** Next.js ignored the setting because it must be a top-level return value. Background updates never happened.

### 3. The Docker Virtual Hostname Bug (Crucial)
At runtime, the frontend container was trying to fetch data from `http://localhost:3001`.
- **Impact:** In a Docker environment, `localhost` inside a container refers to the container itself. The backend was only reachable via its service alias `backend`. This caused all runtime server-side data fetching to fail, resulting in "Page not found" even if the page existed in Payload.

---

## 🛠️ Changes Implemented

### 1. Server-Side Rendering (SSR) Refactor
- **File:** `frontend/src/pages/[[...slug]].js`
- **Action:** Replaced `getStaticPaths` + `getStaticProps` with `getServerSideProps`.
- **Result:** Next.js now fetches data from the backend on **every request**. Content changes are reflected instantly upon browser refresh.

### 2. Docker Network Networking Fix
- **File:** `scripts/docker-compose.yml` & `scripts/compose.frontend-image.yml`
- **Action:** Added `PAYLOAD_INTERNAL_URL=http://backend:3001` to the frontend environment.
- **Action:** Updated `[[...slug]].js` to use this internal URL for server-side fetches while keeping `NEXT_PUBLIC_PAYLOAD_URL` for the client-side (browser).

### 3. Environment Synchronization
- **File:** `scripts/.env` (Live) & `scripts/.env.example`
- **Action:** Added `REVALIDATION_SECRET` and `PAYLOAD_INTERNAL_URL`.
- **Action:** Generated a secure revalidation secret for the live environment.

### 4. Build Script Optimization
- **File:** `scripts/build-frontend-with-backend.sh`
- **Action:** Removed the requirement for the backend to have pages during the build, as routes are no longer snapshotted at build time.

---

## 📄 Consolidated Documents
The following documents have been moved to the project root for your repository:

1. **`changelog.md`** (This file)
2. **`isr-revalidation-guide.md`** — Comprehensive guide on the new SSR architecture.
3. **`ssr-implementation-plan.md`** — The technical plan approved for this refactor.
4. **`final-walkthrough.md`** — Verification steps and final results.
5. **`task-checklist.md`** — Detailed breakdown of every step taken.

---

## ⚡ Summary of New Workflow
- **Edit Content:** Save in Payload → Refresh Browser (Instant).
- **New Page:** Save in Payload → Navigate to URL (Instant).
- **New Code/Component:** Write code → Run `./scripts/rebuild.sh`.
