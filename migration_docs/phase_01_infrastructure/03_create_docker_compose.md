# Task: Create docker-compose.yml

## Objective
Create the `docker-compose.yml` file at the project root defining the four required services: Nginx, PHP-FPM, PostgreSQL 15, and Redis.

## Context
The `docker-compose.yml` is the single orchestration file for the entire local and CI environment. It must be deterministic and version-pinned to avoid drift.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15 (exact image: `postgres:15-alpine`)
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A
- All service names must match referencing configs (e.g., `fastcgi_pass app:9000`)

## Inputs
- `docker/nginx/default.conf` (from Task 02)
- `docker/php/local.ini` (from Task 02)
- `backend/` Laravel project directory (from Task 01)

## Expected Output
A `docker-compose.yml` file at the project root with the following services:

| Service | Image | Port Mapping | Notes |
|---|---|---|---|
| `nginx` | `nginx:alpine` | `8080:80` | Reverse proxy to PHP-FPM |
| `app` | Custom PHP-FPM Dockerfile | none (internal) | Laravel application service |
| `postgres` | `postgres:15-alpine` | `5432:5432` | Primary database |
| `redis` | `redis:alpine` | `6379:6379` | Cache + queue backend |

## Required Schema (if database task)
N/A

## Implementation Steps
1. Create `Dockerfile` for the PHP-FPM app service at project root:
   ```dockerfile
   FROM php:8.3-fpm-alpine

   RUN apk add --no-cache postgresql-dev \
       && docker-php-ext-install pdo pdo_pgsql

   COPY docker/php/local.ini /usr/local/etc/php/conf.d/local.ini

   WORKDIR /var/www
   COPY backend/ .

   RUN chown -R www-data:www-data /var/www
   ```
2. Create `docker-compose.yml` at project root:
   ```yaml
   version: '3.8'

   services:
     nginx:
       image: nginx:alpine
       ports:
         - "8080:80"
       volumes:
         - ./backend:/var/www
         - ./docker/nginx/default.conf:/etc/nginx/conf.d/default.conf
       depends_on:
         - app

     app:
       build:
         context: .
         dockerfile: Dockerfile
       volumes:
         - ./backend:/var/www
       environment:
         - DB_CONNECTION=pgsql
         - DB_HOST=postgres
         - DB_PORT=5432
         - DB_DATABASE=${DB_DATABASE}
         - DB_USERNAME=${DB_USERNAME}
         - DB_PASSWORD=${DB_PASSWORD}
       depends_on:
         - postgres
         - redis

     postgres:
       image: postgres:15-alpine
       ports:
         - "5432:5432"
       environment:
         POSTGRES_DB: ${DB_DATABASE}
         POSTGRES_USER: ${DB_USERNAME}
         POSTGRES_PASSWORD: ${DB_PASSWORD}
       volumes:
         - pgdata:/var/lib/postgresql/data

     redis:
       image: redis:alpine
       ports:
         - "6379:6379"

   volumes:
     pgdata:
   ```
3. Add the required environment variables to `backend/.env`:
   ```
   DB_CONNECTION=pgsql
   DB_HOST=postgres
   DB_PORT=5432
   DB_DATABASE=inventory
   DB_USERNAME=laravel
   DB_PASSWORD=secret
   ```

## Acceptance Criteria
- `docker-compose.yml` exists at project root.
- `Dockerfile` exists at project root.
- `docker-compose.yml` declares exactly 4 services: `nginx`, `app`, `postgres`, `redis`.
- PostgreSQL image is pinned to `postgres:15-alpine`.
- `pgdata` named volume is declared.
- `backend/.env` contains `DB_CONNECTION=pgsql`.

## Validation Commands
```bash
# Verify docker-compose.yml exists
ls docker-compose.yml

# Verify 4 services declared
grep "^  [a-z]" docker-compose.yml | wc -l

# Verify postgres image version
grep "postgres:15-alpine" docker-compose.yml

# Verify named volume
grep "pgdata" docker-compose.yml

# Verify .env DB connection
grep "DB_CONNECTION=pgsql" backend/.env
```
