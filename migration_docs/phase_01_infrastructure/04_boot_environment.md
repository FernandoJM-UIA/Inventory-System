# Task: Boot Environment and Verify Connectivity

## Objective
Start all Docker services defined in `docker-compose.yml` and verify that all four containers are running and that PostgreSQL and Redis are reachable from the `app` container.

## Context
Booting the environment and verifying connectivity is a prerequisite for all migration, seeding, and API work. A failed connectivity check at this stage blocks all subsequent phases.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A

## Inputs
- `docker-compose.yml` (from Task 03)
- `Dockerfile` (from Task 03)
- `backend/.env` with correct DB credentials (from Task 03)

## Expected Output
- All 4 Docker containers are running: `nginx`, `app`, `postgres`, `redis`.
- Laravel can connect to PostgreSQL from within the `app` container.
- Laravel can connect to Redis from within the `app` container.
- Nginx responds on `http://localhost:8080`.

## Required Schema (if database task)
N/A

## Implementation Steps
1. Build and start all containers:
   ```bash
   docker compose up -d --build
   ```
2. Wait approximately 10 seconds for PostgreSQL to initialize.
3. Verify all containers are up:
   ```bash
   docker compose ps
   ```
4. Test PostgreSQL connectivity from within the `app` container:
   ```bash
   docker compose exec app php artisan db:show
   ```
5. Test Redis connectivity:
   ```bash
   docker compose exec app php artisan tinker --execute="Redis::ping();"
   ```
6. Test Nginx HTTP response:
   ```bash
   curl -o /dev/null -s -w "%{http_code}" http://localhost:8080
   ```

## Acceptance Criteria
- `docker compose ps` shows all 4 services with status `running`.
- `php artisan db:show` returns PostgreSQL connection info without error.
- Redis ping returns `+PONG`.
- `curl http://localhost:8080` returns HTTP status `200` or `302`.

## Validation Commands
```bash
# Check all containers running
docker compose ps | grep "running"

# Verify DB connectivity
docker compose exec app php artisan db:show

# Verify Redis
docker compose exec app php artisan tinker --execute="echo Redis::ping();"

# Verify Nginx
curl -o /dev/null -s -w "%{http_code}\n" http://localhost:8080
```
