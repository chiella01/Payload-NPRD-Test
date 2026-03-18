# Walkthrough: SSR Refactor & Docker Network Fix

We have successfully refactored the frontend to use **Server-Side Rendering (SSR)**. This ensures that every page request fetches the latest content from Payload CMS, eliminating the need for rebuilds when content is updated or new pages are created using existing blocks.

## Changes Made

### 1. SSR Implementation
Changed `frontend/src/pages/[[...slug]].js` from SSG (`getStaticPaths` + `getStaticProps`) to SSR (`getServerSideProps`).
- **Benefit:** Instant content propagation.
- **Benefit:** Proper 404 handling for non-existent slugs.

### 2. Docker Network Fixed
Added `PAYLOAD_INTERNAL_URL=http://backend:3001` to the environment.
- **Problem:** At runtime, the frontend container was trying to reach the backend via `localhost`, which failed.
- **Fix:** Switched to the Docker internal service name `backend`.

### 3. Environment & Scripts Updated
- Updated `scripts/.env` with `PAYLOAD_INTERNAL_URL` and `REVALIDATION_SECRET`.
- Simplified `scripts/build-frontend-with-backend.sh` since the build no longer needs to fetch route snapshots from a running backend.

## Verification Results

We verified the fix by starting the containers and running health checks from the host:

| Test Case | Command | Result |
|---|---|---|
| **About Page** | `curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/about` | **200 OK** ✅ |
| **Non-existent Page** | `curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/broken-slug` | **404 Not Found** ✅ |
| **Env Check** | `cat scripts/.env` | **Verified** ✅ |

## Final State Summary

- ✅ **Content changes:** Just refresh the browser.
- ✅ **New pages:** Available instantly at their URL after saving in Payload.
- ✅ **Rebuild needed?** Only when you code a **new React component** that doesn't exist in the project yet.

The updated documentation is available at [isr-revalidation-guide.md](file:///home/ubuntu/Payload-NPRD/isr-revalidation-guide.md).



