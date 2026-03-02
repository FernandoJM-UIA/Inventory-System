# Task: Enable pgcrypto Extension

## Objective
Create and run a Laravel migration that enables the `pgcrypto` PostgreSQL extension, which provides the `gen_random_uuid()` function required for UUID primary key generation.

## Context
All tables in this system use UUID primary keys. `gen_random_uuid()` from `pgcrypto` is the PostgreSQL-native, deterministic method for generating UUIDs. This extension must be enabled before any table is created — it is a prerequisite for all subsequent database migrations.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes — this migration only enables the extension
- Must not introduce breaking changes: Extension enabling is idempotent (`CREATE EXTENSION IF NOT EXISTS`)

## Inputs
- Running PostgreSQL 15 container (from Phase 01)
- Database named `inventory` (created via Docker environment variables)

## Expected Output
- Laravel migration file: `database/migrations/YYYY_MM_DD_000000_enable_pgcrypto.php`
- `pgcrypto` extension present in PostgreSQL `inventory` database
- `gen_random_uuid()` callable from any subsequent migration or query

## Required Schema (if database task)
N/A — This task enables a database extension, not a table schema.

## Implementation Steps
1. Generate the migration:
   ```bash
   docker compose exec app php artisan make:migration enable_pgcrypto
   ```
2. Edit the generated migration file to contain:
   ```php
   <?php

   use Illuminate\Database\Migrations\Migration;
   use Illuminate\Support\Facades\DB;

   return new class extends Migration
   {
       public function up(): void
       {
           DB::statement('CREATE EXTENSION IF NOT EXISTS pgcrypto;');
       }

       public function down(): void
       {
           DB::statement('DROP EXTENSION IF EXISTS pgcrypto;');
       }
   };
   ```
3. Run only this migration:
   ```bash
   docker compose exec app php artisan migrate --path=database/migrations/YYYY_MM_DD_000000_enable_pgcrypto.php
   ```

## Acceptance Criteria
- Migration file exists under `database/migrations/`.
- `pgcrypto` extension is listed in pg_extension table.
- `SELECT gen_random_uuid();` executes without error in the database.

## Validation Commands
```bash
# Verify extension is enabled
docker compose exec postgres psql -U laravel -d inventory -c "\dx pgcrypto"

# Verify gen_random_uuid() works
docker compose exec postgres psql -U laravel -d inventory -c "SELECT gen_random_uuid();"

# Verify migration was recorded
docker compose exec app php artisan migrate:status | grep "enable_pgcrypto"
```
