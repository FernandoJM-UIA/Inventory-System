# Task: Install and Configure Laravel Sanctum

## Objective
Install Laravel Sanctum via the `php artisan install:api` command, configure it for mobile token-based authentication, and verify the `personal_access_tokens` table exists.

## Context
Laravel Sanctum provides stateless token-based API authentication suitable for mobile clients. The Flutter app will send a Bearer token on all authenticated requests. Sanctum is the only supported auth driver for this system — do not install Passport.

## Constraints
- Laravel version: 11 (use `php artisan install:api`, NOT `composer require laravel/sanctum`)
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A
- Do NOT use session-based auth. Use `auth:sanctum` middleware exclusively.

## Inputs
- Running `app` container (Phase 01)
- `users` table (Phase 02 Task 04)

## Expected Output
- `personal_access_tokens` table exists in PostgreSQL
- `config/sanctum.php` published and present
- `api` middleware group uses `auth:sanctum`

## Required Schema (if database task)

### `personal_access_tokens` table (created by Sanctum — verify only, do not modify)

| Column | Type | Notes |
|---|---|---|
| `id` | bigint | Sanctum default — NOT UUID |
| `tokenable_type` | varchar | Polymorphic |
| `tokenable_id` | uuid | FK to users (with UUID) |
| `name` | varchar | Token name |
| `token` | varchar(64) | Hashed token |
| `abilities` | text | JSON |
| `last_used_at` | timestamp | |
| `expires_at` | timestamp | |
| `created_at` | timestamp | |
| `updated_at` | timestamp | |

> ⚠ NOTE: Sanctum uses `bigint` for `id` on this table. This is expected and should not be changed.

## Implementation Steps
1. Run Sanctum installer inside Docker:
   ```bash
   docker compose exec app php artisan install:api
   ```
2. Run the Sanctum migration:
   ```bash
   docker compose exec app php artisan migrate
   ```
3. In `app/Models/User.php`, add the `HasApiTokens` trait:
   ```php
   use Laravel\Sanctum\HasApiTokens;
   // ...
   class User extends Authenticatable {
       use HasApiTokens, HasUuids;
   ```
4. Verify `routes/api.php` was created by the installer.
5. In `bootstrap/app.php`, confirm the `api` middleware group uses `auth:sanctum`.

## Acceptance Criteria
- `personal_access_tokens` table exists in PostgreSQL.
- `app/Models/User.php` uses `HasApiTokens` trait.
- `routes/api.php` file exists.
- `php artisan route:list` shows Sanctum routes without error.

## Validation Commands
```bash
# Verify personal_access_tokens table
docker compose exec postgres psql -U laravel -d inventory -c "\dt personal_access_tokens"

# Verify User model has HasApiTokens
grep "HasApiTokens" backend/app/Models/User.php

# Verify routes/api.php exists
ls backend/routes/api.php

# Verify route list works (no fatal errors)
docker compose exec app php artisan route:list --compact 2>&1 | head -20
```
