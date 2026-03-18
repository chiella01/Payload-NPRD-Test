# SSR Refactor: Automatic Content Propagation

## Code Changes
- [x] `frontend/src/pages/[[...slug]].js` — replace getStaticPaths+getStaticProps with getServerSideProps
- [x] `scripts/docker-compose.yml` — add PAYLOAD_INTERNAL_URL to frontend env
- [x] `scripts/compose.frontend-image.yml` — add PAYLOAD_INTERNAL_URL runtime env
- [x] `scripts/.env.example` — document PAYLOAD_INTERNAL_URL
- [x] `scripts/build-frontend-with-backend.sh` — simplify (remove page-count check)
- [x] `scripts/.env` — update with live values

## Documentation (Project Root)
- [x] `isr-revalidation-guide.md` — update to explain SSR architecture
- [x] `commands.md` — update When to rebuild section

## Verification
- [x] Restart frontend container
- [x] Verify /about loads without rebuild
- [x] Verify content change appears immediately on refresh
- [x] Verify non-existent pages return 404
