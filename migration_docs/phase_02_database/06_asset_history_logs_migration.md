# Task: Asset History Logs Migration

## Objective
Create and run the Laravel migration for the `asset_history_logs` table, which records every state change or action performed on an asset.

## Context
Audit trails are mandatory for enterprise inventory systems. Every update to an asset — status changes, assignments, location moves — must generate an immutable history record. This table is also the target for future table partitioning (Phase 08 Task 03).

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A (new table)
- Primary keys: UUID via `pgcrypto`
- Requires: `assets` table (Task 05), `users` table (Task 04)
- This table is append-only. No UPDATE or DELETE operations should occur on it.

## Inputs
- `assets` table (Task 05)
- `users` table (Task 04)
- `pgcrypto` extension (Task 01)

## Expected Output
- `asset_history_logs` table created with all columns and indexes
- Ready to receive audit records
- Structured for future partitioning by `created_at`

## Required Schema (if database task)

### `asset_history_logs` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `asset_id` | `uuid` | NOT NULL | — | FK + INDEX | FK → `assets.id` ON DELETE CASCADE |
| `performed_by_user_id` | `uuid` | NULL | — | FK + INDEX | FK → `users.id` ON DELETE SET NULL |
| `action` | `varchar(100)` | NOT NULL | — | INDEX | e.g., `status_changed`, `assigned`, `location_updated` |
| `previous_state` | `jsonb` | NULL | — | — | Snapshot of values before change |
| `new_state` | `jsonb` | NOT NULL | — | — | Snapshot of values after change |
| `notes` | `text` | NULL | — | — | Optional human note |
| `ip_address` | `varchar(45)` | NULL | — | — | IPv4 or IPv6 |
| `user_agent` | `text` | NULL | — | — | Client user agent string |
| `created_at` | `timestamptz` | NOT NULL | `now()` | INDEX | Used for future partitioning key |

> ⚠ NOTE: This table has no `updated_at` column — history records are immutable.

## Implementation Steps
1. Generate migration:
   ```bash
   docker compose exec app php artisan make:migration create_asset_history_logs_table
   ```
2. Implement migration:
   ```php
   Schema::create('asset_history_logs', function (Blueprint $table) {
       $table->uuid('id')->default(DB::raw('gen_random_uuid()'))->primary();
       $table->uuid('asset_id')->index();
       $table->uuid('performed_by_user_id')->nullable()->index();
       $table->string('action', 100)->index();
       $table->jsonb('previous_state')->nullable();
       $table->jsonb('new_state');
       $table->text('notes')->nullable();
       $table->string('ip_address', 45)->nullable();
       $table->text('user_agent')->nullable();
       $table->timestampTz('created_at')->useCurrent()->index();

       $table->foreign('asset_id')->references('id')->on('assets')->onDelete('cascade');
       $table->foreign('performed_by_user_id')->references('id')->on('users')->onDelete('set null');
   });
   ```
3. Run migration:
   ```bash
   docker compose exec app php artisan migrate
   ```

## Acceptance Criteria
- `asset_history_logs` table exists with all 10 columns.
- No `updated_at` column exists on this table.
- `asset_id` foreign key has `ON DELETE CASCADE`.
- `performed_by_user_id` has `ON DELETE SET NULL`.
- `created_at` column is indexed.
- `action` column is indexed.
- `previous_state` is nullable; `new_state` is NOT NULL.

## Validation Commands
```bash
# Verify table structure (no updated_at)
docker compose exec postgres psql -U laravel -d inventory -c "\d asset_history_logs"

# Verify FK cascade behavior
docker compose exec postgres psql -U laravel -d inventory -c "SELECT conname, confdeltype FROM pg_constraint WHERE conrelid='asset_history_logs'::regclass AND contype='f';"

# Verify new_state NOT NULL
docker compose exec postgres psql -U laravel -d inventory -c "SELECT is_nullable FROM information_schema.columns WHERE table_name='asset_history_logs' AND column_name='new_state';"

# Count indexes (should be at least 4: PK, asset_id, action, created_at)
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM pg_indexes WHERE tablename='asset_history_logs';"
```
