# Migrate to AWS RDS PostgreSQL

This implementation plan details the changes required to connect the application to an existing PostgreSQL database on AWS RDS, instead of the current local Docker container.

## User Review Required

> [!CAUTION]
> You will need to provide the actual AWS RDS connection string (credentials, endpoint, port, and database name) in the `.env` file for this to work. I will modify the scripts to read the string, but you MUST provide the correct credentials. Ensure the RDS instance's Security Group allows incoming connections from your deployment environment (e.g., your EC2 instance or local machine).

## Proposed Changes

We will remove the local `postgres` container from the Docker Compose setup and update all scripts to rely solely on the `DATABASE_URI` environment variable, which will point to RDS.

### Environment Configuration

#### [MODIFY] backend/.env.example
- Update `DATABASE_URI` holding value to demonstrate AWS RDS format: `postgresql://sparxadmin:TestPassword123abc@rds-cluster-shared-services-nprd.ceju0si60sth.us-east-1.rds.amazonaws.com:5432/sparxdb?sslmode=require`.

#### [MODIFY] scripts/.env
- Update the actual `DATABASE_URI` variable to point to your RDS instance.
- Update `PAYLOAD_SECRET` to the new value provided.
- Remove `POSTGRES_USER`, `POSTGRES_PASSWORD`, and `POSTGRES_DB` as they are only used for the local container.

---

### Docker Configuration

#### [MODIFY] scripts/docker-compose.yml
- Remove the `postgres` service completely.
- Remove the `postgres_data` volume completely.
- Remove the `depends_on: postgres` block from both the `migrate` and `backend` services.
- Update the `DATABASE_URI` environment variable for `migrate` and `backend` to use `${DATABASE_URI}` directly, instead of combining the variables inside the compose file.

---

### Deployment Scripts

#### [MODIFY] scripts/migrate.sh
- Remove the commands that start the local `postgres` container: `docker compose ... up -d postgres`.
- Remove the loop that waits for the local `postgres` container to become ready via `pg_isready`.

#### [MODIFY] scripts/up.sh
- Remove the command that starts the local `postgres` container: `docker compose ... up -d postgres`.

#### [MODIFY] scripts/build-frontend-with-backend.sh
- Modify the command that starts postgres and backend (`docker compose ... up -d postgres backend`) to only start the backend (`docker compose ... up -d backend`).

## Verification Plan

### Automated Tests
- Once changes are made, run `./scripts/up.sh` and verify that the application backend successfully connects without attempting to start a local `postgres` container.

### Manual Verification
1. Open the Payload Admin panel at `http://localhost:3001/admin` and verify that users and pages data correspond to what is in your RDS database.
2. Ensure you can log in, create a post, and read it from the frontend to verify read/write access to the RDS cluster.
