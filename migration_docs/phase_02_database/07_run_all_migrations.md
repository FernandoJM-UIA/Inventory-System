# Task: Run All Database Migrations

## Objective
Execute all Phase 02 migrations in the correct dependency order and verify the complete database schema is installed.

## Context
This is the consolidation task for Phase 02. It ensures all individual migrations run without error and that the resulting schema matches the full expected state. This task runs all migrations collectively — not individually.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes — this only runs existing migrations
- Must not introduce breaking changes: All migrations must be idempotent (already handled by individual tasks)

## Inputs
All migration files created in Tasks 01–06:
1. `enable_pgcrypto`
2. `create_locations_table`
3. `create_categories_table`
4. `create_manufacturers_table`
5. `create_asset_models_table`
6. `create_roles_table`
7. `create_permissions_table`
8. `create_role_has_permissions_table`
9. `create_users_table`
10. `create_user_has_roles_table`
11. `create_assets_table`
12. `create_asset_history_logs_table`

## Expected Output
- 12 migrations recorded in `migrations` table with status `Ran`.
- All 11 domain tables exist in PostgreSQL.
- No migration errors in output.

## Required Schema (if database task)
N/A — This task verifies schema, not defines it.

## Implementation Steps
1. Ensure all containers are running:
   ```bash
   docker compose ps
   ```
2. Run all pending migrations:
   ```bash
   docker compose exec app php artisan migrate
   ```
3. If any migration fails, read the output, reference the failing task's spec file, and remediate.
4. Verify migration status:
   ```bash
   docker compose exec app php artisan migrate:status
   ```

## Acceptance Criteria
- `php artisan migrate` exits with status 0.
- `php artisan migrate:status` shows all 12 migrations as `Ran`.
- All 11 tables exist: `locations`, `categories`, `manufacturers`, `asset_models`, `roles`, `permissions`, `role_has_permissions`, `users`, `user_has_roles`, `assets`, `asset_history_logs`.
- No pending migrations remain.

## Validation Commands
```bash
# Run migrations
docker compose exec app php artisan migrate

# Check status — all should show "Ran"
docker compose exec app php artisan migrate:status

# Count domain tables (should be 11 + migrations table = 12)
docker compose exec postgres psql -U laravel -d inventory -c "\dt" | grep -v "^$" | tail -n +3 | wc -l

# List all tables
docker compose exec postgres psql -U laravel -d inventory -c "\dt"
```
