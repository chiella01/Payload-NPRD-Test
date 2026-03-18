# Commands to run

Commands you need to run for this setup. Run from the repo root unless otherwise noted.

## Current state summary

- **Stack:** Postgres + Payload backend (port 3001) + Next.js frontend (port 3000), all in Docker. One-command start: `./scripts/up.sh`.
- **Backend:** Working. Admin at http://localhost:3001/admin. Users and Pages collections in use. Migrations run in a Node 20 container (no host Node needed).
- **Frontend:** Uses **Server-Side Rendering (SSR)** — content is fetched from Payload on every request. Content changes and new pages (using existing blocks) appear immediately **without any rebuild**. A rebuild is only needed when a new React block component is added to the codebase.
- **Docs:** [commands.md](commands.md) (this file), [readme.md](readme.md), [plan.md](plan.md), [change.md](change.md), [prerequisites.md](prerequisites.md), [isr-revalidation-guide.md](isr-revalidation-guide.md).

## Prerequisites (one-time)

```bash
# Make the install script executable and run it (skips already-installed tools)
chmod +x scripts/install-prereqs.sh
./scripts/install-prereqs.sh
```

If Docker was already installed and you get **permission denied** when running `docker` without sudo:

```bash
sudo usermod -aG docker $USER
# Then log out and back in, or run:
newgrp docker
```

## Start the stack (PostgreSQL + backend + frontend)

1. Copy the example env file and set at least `PAYLOAD_SECRET` (and optionally `POSTGRES_PASSWORD`):

   ```bash
   cp scripts/.env.example scripts/.env
   # Edit scripts/.env and set PAYLOAD_SECRET to a secure value (min 32 chars).
   ```

2. Start everything with one command (starts postgres, runs Payload migrations to create tables, then backend, then frontend):

   ```bash
   ./scripts/up.sh
   ```

   First run builds the frontend image; later runs reuse it. Use `./scripts/up.sh --build` to force rebuild the frontend.  
   Migrations run inside Docker (Node 20), so you don't need Node/pnpm on the host for them.

3. Open in the browser:

   - Frontend: http://localhost:3000  
   - Backend (Payload admin): http://localhost:3001/admin  

4. View logs:

   ```bash
   ./scripts/compose.sh logs -f
   ```

   **Capture specific logs (for sharing or debugging):**
   - Last N lines of one service: `./scripts/compose.sh logs --tail=100 backend`
   - Last N lines of all: `./scripts/compose.sh logs --tail=50`
   - Only lines matching error/exception/fail: `./scripts/compose.sh logs --tail=150 backend 2>&1 | grep -i -E 'error|exception|fail'`
   - Save to file: `./scripts/compose.sh logs --tail=200 backend > backend-logs.txt 2>&1`
   - Logs from last 5 minutes: `./scripts/compose.sh logs --since 5m backend`
   - Show and save: `./scripts/compose.sh logs --tail=100 backend 2>&1 | tee backend-logs.txt`

5. Stop and remove containers:

   ```bash
   ./scripts/compose.sh down
   ```

   To also remove the Postgres data volume: `./scripts/compose.sh down -v`

## Start again after shutdown

After you shut down your PC, containers stop but data (and the frontend image) stay. From the repo root:

**Full start (same as first time):**
```bash
./scripts/up.sh
```

**Quick start (containers only, no migrate or rebuild):**
```bash
./scripts/compose.sh -f scripts/compose.frontend-image.yml up -d
```

Then open http://localhost:3000 (frontend) and http://localhost:3001/admin (Payload).

## Clean state (fresh start)

If you hit migration errors, "File is not defined", or want a clean DB and images:

```bash
# Stop all containers and remove Postgres data
./scripts/compose.sh down -v

# Optional: remove the frontend image so it rebuilds next time
docker rmi payload-frontend 2>/dev/null || true

# Start again (postgres, migrate, backend, frontend)
./scripts/up.sh
```

## Troubleshooting

### Backend: "Application error: a server-side exception has occurred"

1. **Check backend logs** for the real error:
   ```bash
   ./scripts/compose.sh logs backend
   ```

2. **Set a real PAYLOAD_SECRET** (min 32 chars). The placeholder can cause errors. Generate one:
   ```bash
   openssl rand -base64 32
   ```
   Put the output in `scripts/.env` as `PAYLOAD_SECRET=<paste>`, then restart:
   ```bash
   ./scripts/compose.sh up -d --force-recreate backend
   ```

3. **Database**: Ensure Postgres is healthy and credentials in `scripts/.env` match `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`. Backend uses `DATABASE_URI=postgresql://...@postgres:5432/...` (compose sets this automatically).

### Backend: "relation \"users\" does not exist" (or "pages" does not exist)

The database exists but Payload tables were never created. Run migrations from the repo root:

```bash
./scripts/migrate.sh
```

Then restart the backend: `./scripts/compose.sh up -d --force-recreate backend`.  
Or run **`./scripts/up.sh`** once; it runs migrations before starting the backend.

### Frontend: 404 "This page could not be found"

1. **Page doesn't exist in Payload yet**  
   Go to Payload admin → Collections → Pages and check that a page with the slug matching the URL exists. E.g. for `/about`, the slug must be `about`; for the homepage `/`, the slug must be `index`.

2. **Backend unreachable from the frontend container**  
   The frontend uses `PAYLOAD_INTERNAL_URL=http://backend:3001` to reach the backend via Docker's internal network. Check that both containers are on the same `app` network and the backend is healthy:
   ```bash
   ./scripts/compose.sh logs backend
   ./scripts/compose.sh ps
   ```

3. **Frontend container needs restart after env change**  
   If you recently updated `scripts/.env`, force-recreate the frontend:
   ```bash
   ./scripts/compose.sh up -d --force-recreate frontend
   ```

## Known issues / Next steps

- **Backend: image upload**  
  Fixed. The backend container now mounts a writable volume at `/app/media` (Payload’s default upload dir) and ensures it is owned by the app user on startup. Restart the backend once so the new volume and command apply:  
  `./scripts/compose.sh up -d --force-recreate backend`  
  Then try creating Media again (Select a file, set Alt, Save).

- **Next: build out the Vin Sample page** — See **Populating the frontend page** below.

---

## Populating the frontend page (adding content via the backend)

The homepage at http://localhost:3000 is driven by the Payload page with **slug `index`** (e.g. "Vin Sample"). You add and edit all content in the **backend admin**; the frontend shows it after you rebuild so it picks up the latest data.

### Page and slug model (recommended setup)

Use **one primary page with slug `index`** for the homepage, and give every other page its **own slug**. The frontend maps each slug to a URL. Keep only one page with slug `index` so the homepage is predictable.

| Page name (example) | Slug    | URL                     | Role |
|--------------------|--------|-------------------------|------|
| Home / Primary     | `index`| http://localhost:3000/  | Proves frontend talks to backend; can be minimal or a simple landing. |
| Hero               | `hero` | http://localhost:3000/hero  | Build and demo hero layout here. |
| About              | `about`| http://localhost:3000/about | Same idea: own slug, own layout. |

- **One page with slug `index`** → homepage works; the app is wired to the backend.
- **Other pages** each have a **unique slug** → predictable URLs: `/hero`, `/about`, etc. Create pages in Payload admin, set the slug, add Layout blocks, then rebuild the frontend so the new route is available.

### Step 1: Add content in the backend

1. Open **http://localhost:3001/admin** and log in.
2. **Optional – add images first:**  
   **Collections** → **Media** → **Create New** → choose a file (or Paste URL), set **Alt** (required), Save. You can use these in Hero and Two Column blocks later.
3. **Edit the homepage:**  
   **Collections** → **Pages** → open the page with **slug `index`** (e.g. "Vin Sample").
4. In **Layout**, click **Add Layout** and pick a block. Fill in the fields. You can add several blocks; they appear in order on the frontend.
5. **Save** the page.

### Layout block types

| Block | Use for | Fields |
|-------|---------|--------|
| **Hero Block** | Top banner (title, tagline, CTAs) | **Title**, **Text**, **Primary Button Label**, **Secondary Button Label**, **Background Image** (choose from Media). |
| **Two Column Block** | Section with heading + text + image | **Heading**, **Text**, **Image** (choose from Media), **Direction** (Default = image on right; Reverse = image on left). |

You can leave images empty; title, text, and buttons still show.

### Step 2: Make the frontend show the new content

The frontend fetches page data **at build time**, so after you add or change content in the backend you must **rebuild the frontend** and **restart** it. From the repo root you can either:

**Option A – one script (recommended):**
```bash
chmod +x scripts/rebuild.sh   # only needed once
./scripts/rebuild.sh
```

**Option B – run the two commands yourself:**
```bash
./scripts/build-frontend-with-backend.sh
./scripts/compose.sh -f scripts/compose.frontend-image.yml up -d --force-recreate frontend
```

Then open **http://localhost:3000** and refresh. You should see your new or updated content.

**When to run these commands:**
- You added or edited **Layout** blocks (Hero, Two Column) on a page.
- You added or changed **Media** used in those blocks.
- You created a **new page** or changed a page **slug** (so routes update).
