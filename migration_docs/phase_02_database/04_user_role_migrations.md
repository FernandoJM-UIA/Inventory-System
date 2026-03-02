# Task: User & Role Migrations (RBAC Foundation)

## Objective
Create and run Laravel migrations for the `roles`, `permissions`, `role_has_permissions`, `users`, and `user_has_roles` tables, forming the complete RBAC foundation.

## Context
The RBAC system controls all access in the API. Users are assigned roles; roles have permissions. The Gate logic in Phase 03 depends on this schema being correct and fully indexed. This task replaces Laravel's default `users` migration — do not use the framework-generated `create_users_table` migration.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: Delete the default Laravel `create_users_table` migration before running.
- Primary keys: UUID via `pgcrypto`
- Requires: `pgcrypto` extension (Task 01)

## Inputs
- `pgcrypto` extension enabled (Task 01)
- Default Laravel `users` migration must be deleted before this runs

## Expected Output
- `roles` table
- `permissions` table
- `role_has_permissions` pivot table
- `users` table (custom, not Laravel default)
- `user_has_roles` pivot table

## Required Schema (if database task)

### `roles` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `name` | `varchar(100)` | NOT NULL | — | UNIQUE | e.g., "superadmin", "manager" |
| `display_name` | `varchar(255)` | NULL | — | — | Human-readable |
| `description` | `text` | NULL | — | — | |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

### `permissions` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `name` | `varchar(100)` | NOT NULL | — | UNIQUE | e.g., "assets.create" |
| `description` | `text` | NULL | — | — | |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

### `role_has_permissions` table (pivot)

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `role_id` | `uuid` | NOT NULL | — | FK + COMPOSITE PK | |
| `permission_id` | `uuid` | NOT NULL | — | FK + COMPOSITE PK | |

### `users` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `name` | `varchar(255)` | NOT NULL | — | — | |
| `email` | `varchar(255)` | NOT NULL | — | UNIQUE | |
| `email_verified_at` | `timestamptz` | NULL | — | — | |
| `password` | `varchar(255)` | NOT NULL | — | — | bcrypt hash |
| `employee_id` | `varchar(100)` | NULL | — | UNIQUE | Optional internal ID |
| `department_id` | `uuid` | NULL | — | FK + INDEX | ⚠ REQUIRES HUMAN CONFIRMATION: `departments` table not yet defined in roadmap |
| `is_active` | `boolean` | NOT NULL | `true` | INDEX | Soft disable users |
| `remember_token` | `varchar(100)` | NULL | — | — | |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

### `user_has_roles` table (pivot)

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `user_id` | `uuid` | NOT NULL | — | FK + COMPOSITE PK | |
| `role_id` | `uuid` | NOT NULL | — | FK + COMPOSITE PK | |

## Implementation Steps
1. Delete the default Laravel users migration:
   ```bash
   rm backend/database/migrations/0001_01_01_000000_create_users_table.php
   ```
2. Generate migrations in order:
   ```bash
   docker compose exec app php artisan make:migration create_roles_table
   docker compose exec app php artisan make:migration create_permissions_table
   docker compose exec app php artisan make:migration create_role_has_permissions_table
   docker compose exec app php artisan make:migration create_users_table
   docker compose exec app php artisan make:migration create_user_has_roles_table
   ```
3. Implement each migration following the Required Schema above.
4. Run all:
   ```bash
   docker compose exec app php artisan migrate
   ```

## Acceptance Criteria
- `roles`, `permissions`, `role_has_permissions`, `users`, `user_has_roles` tables all exist.
- `users.email` has a UNIQUE constraint.
- `users.id` defaults to `gen_random_uuid()`.
- `role_has_permissions` has a composite primary key of `(role_id, permission_id)`.
- `user_has_roles` has a composite primary key of `(user_id, role_id)`.
- No Laravel default `password_reset_tokens` migration conflict exists.

## Validation Commands
```bash
# Verify all tables exist
docker compose exec postgres psql -U laravel -d inventory -c "\dt roles permissions role_has_permissions users user_has_roles"

# Verify users UUID default
docker compose exec postgres psql -U laravel -d inventory -c "SELECT column_default FROM information_schema.columns WHERE table_name='users' AND column_name='id';"

# Verify users.email unique
docker compose exec postgres psql -U laravel -d inventory -c "SELECT indexname FROM pg_indexes WHERE tablename='users' AND indexname LIKE '%email%';"

# Verify composite PKs on pivots
docker compose exec postgres psql -U laravel -d inventory -c "SELECT conname, contype FROM pg_constraint WHERE conrelid='role_has_permissions'::regclass AND contype='p';"
```
