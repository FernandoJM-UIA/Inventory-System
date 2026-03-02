# Task: Generate Laravel Application Key

## Objective
Generate and set the `APP_KEY` value in `backend/.env` using the `php artisan key:generate` command executed inside the `app` Docker container.

## Context
Laravel requires a unique 32-character application key for encryption and session security. Without it, the application will throw a `RuntimeException` on every request. This must be generated inside the Docker container to match the container's PHP environment.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes (must run inside `app` container)
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: The key must remain stable after generation — do not regenerate once users or encrypted data exist.

## Inputs
- Running `app` Docker container (from Task 04).
- `backend/.env` file with `APP_KEY=` line present (from Task 01).

## Expected Output
- `backend/.env` contains `APP_KEY=base64:...` with a 44-character base64-encoded value.
- Laravel application serves requests without `No application encryption key has been specified` errors.

## Required Schema (if database task)
N/A

## Implementation Steps
1. Verify the `app` container is running:
   ```bash
   docker compose ps app
   ```
2. Run key generation inside the container:
   ```bash
   docker compose exec app php artisan key:generate
   ```
3. Verify the key was written to `.env`:
   ```bash
   grep "APP_KEY" backend/.env
   ```

## Acceptance Criteria
- `backend/.env` contains a line matching `APP_KEY=base64:[A-Za-z0-9+/=]{44}`.
- Running `docker compose exec app php artisan --version` returns without error.
- No `RuntimeException` related to missing application key appears in `backend/storage/logs/laravel.log`.

## Validation Commands
```bash
# Verify APP_KEY is set
grep "APP_KEY=base64:" backend/.env

# Verify artisan runs without key error
docker compose exec app php artisan --version

# Check logs for key-related errors
grep -i "encryption key" backend/storage/logs/laravel.log 2>/dev/null && echo "ERROR FOUND" || echo "OK"
```
