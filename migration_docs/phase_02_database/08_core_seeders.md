# Task: Create and Run Core Seeders

## Objective
Create Laravel database seeders that populate the minimum required data: a Superadmin role, all system permissions, the Superadmin user, and predefined reference data (locations, categories).

## Context
Seeders provide the initial state required before the API can be tested or the ETL can run. The Superadmin user and role must exist before any authenticated API call can be made.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes — seeders must not touch tables outside their scope
- Must not introduce breaking changes: Seeders must be idempotent (use `updateOrCreate` / `firstOrCreate`)
- Superadmin password must be set via `.env` — never hardcoded in seeder code.

## Inputs
- All Phase 02 tables created and migrated (Task 07)
- `SUPERADMIN_EMAIL` and `SUPERADMIN_PASSWORD` environment variables set in `backend/.env`

## Expected Output
- `superadmin` role exists in `roles` table with `name = 'superadmin'`
- All defined system permissions exist in `permissions` table
- Superadmin role has all permissions in `role_has_permissions`
- Superadmin user exists in `users` table with `is_active = true`
- Superadmin user is assigned the `superadmin` role in `user_has_roles`
- Predefined locations (at minimum one root location) exist
- Predefined categories (at minimum one root category) exist

## Required Schema (if database task)
N/A — Seeders insert data; schema is defined in Tasks 02–06.

## Minimum Permission List

| Permission Name | Description |
|---|---|
| `assets.view` | View any asset |
| `assets.create` | Create a new asset |
| `assets.update` | Update an existing asset |
| `assets.delete` | Delete an asset |
| `assets.assign` | Assign an asset to a user |
| `users.view` | View users |
| `users.create` | Create a user |
| `users.update` | Update a user |
| `users.delete` | Delete a user |
| `roles.manage` | Create and assign roles/permissions |
| `reports.view` | View inventory reports |

> ⚠ REQUIRES HUMAN CONFIRMATION: Final permission list must be approved before seeder is finalized.

## Implementation Steps
1. Generate seeders:
   ```bash
   docker compose exec app php artisan make:seeder RoleSeeder
   docker compose exec app php artisan make:seeder PermissionSeeder
   docker compose exec app php artisan make:seeder SuperadminUserSeeder
   docker compose exec app php artisan make:seeder LocationSeeder
   docker compose exec app php artisan make:seeder CategorySeeder
   ```
2. In each seeder, use `firstOrCreate` for idempotency.
3. In `SuperadminUserSeeder`, read credentials from `env('SUPERADMIN_EMAIL')` and `env('SUPERADMIN_PASSWORD')`.
4. Wire seeders in `DatabaseSeeder::run()` in correct order:
   ```php
   $this->call([
       RoleSeeder::class,
       PermissionSeeder::class,
       SuperadminUserSeeder::class,
       LocationSeeder::class,
       CategorySeeder::class,
   ]);
   ```
5. Add to `backend/.env`:
   ```
   SUPERADMIN_EMAIL=superadmin@example.com
   SUPERADMIN_PASSWORD=change_me_immediately
   ```
6. Run seeders:
   ```bash
   docker compose exec app php artisan db:seed
   ```

## Acceptance Criteria
- `roles` table contains a row with `name = 'superadmin'`.
- `permissions` table contains at least 11 rows matching the permission list above.
- `role_has_permissions` contains all 11 permissions assigned to the superadmin role.
- `users` table contains the superadmin user with `is_active = true`.
- `user_has_roles` contains one row linking superadmin user to superadmin role.
- Running `php artisan db:seed` twice does NOT create duplicate rows.

## Validation Commands
```bash
# Verify superadmin role
docker compose exec postgres psql -U laravel -d inventory -c "SELECT name FROM roles WHERE name='superadmin';"

# Verify permissions count
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM permissions;"

# Verify superadmin user
docker compose exec postgres psql -U laravel -d inventory -c "SELECT email, is_active FROM users WHERE email='superadmin@example.com';"

# Verify role assignment
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM user_has_roles;"

# Test idempotency (second run should not add rows)
docker compose exec app php artisan db:seed
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM roles;"
```
