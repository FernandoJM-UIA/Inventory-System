# Task: Core Assets Table Migration (Optimistic Locking + JSONB)

## Objective
Create and run the Laravel migration for the `assets` table — the central entity of the system. It must include optimistic locking via a `lock_version` integer column and a `metadata` JSONB column for flexible prototype data overflow.

## Context
The `assets` table is the most critical table in the system. It must support:
- UUID primary keys
- Full referential integrity to locations, models, and users
- Optimistic locking to prevent concurrent write conflicts (returns HTTP 409)
- JSONB `metadata` for any legacy prototype fields that don't map to explicit columns
- A status enum enforced at the database level

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A (new table)
- Primary keys: UUID via `pgcrypto`
- Requires: `locations`, `asset_models`, `users` tables (Tasks 02, 03, 04)

## Inputs
- `locations` table (Task 02)
- `asset_models` table (Task 03)
- `users` table (Task 04)
- `pgcrypto` extension (Task 01)

## Expected Output
- `assets` table created with all columns, indexes, and constraints
- `asset_status` PostgreSQL ENUM type created
- GIN index on `metadata` jsonb column
- `lock_version` column present for optimistic locking

## Required Schema (if database task)

### `assets` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `asset_tag` | `varchar(100)` | NOT NULL | — | UNIQUE | Human-readable unique identifier |
| `serial_number` | `varchar(255)` | NULL | — | UNIQUE | |
| `name` | `varchar(255)` | NOT NULL | — | — | |
| `description` | `text` | NULL | — | — | |
| `asset_model_id` | `uuid` | NULL | — | FK + INDEX | FK → `asset_models.id` |
| `location_id` | `uuid` | NULL | — | FK + INDEX | FK → `locations.id` |
| `assigned_to_user_id` | `uuid` | NULL | — | FK + INDEX | FK → `users.id` |
| `status` | `asset_status` (ENUM) | NOT NULL | `'available'` | INDEX | ENUM: `available`, `assigned`, `under_maintenance`, `retired`, `lost` |
| `purchase_date` | `date` | NULL | — | — | |
| `purchase_cost` | `numeric(12,2)` | NULL | — | — | |
| `warranty_expires_at` | `date` | NULL | — | — | |
| `metadata` | `jsonb` | NULL | `'{}'` | GIN INDEX | Overflow from prototype |
| `lock_version` | `integer` | NOT NULL | `0` | — | Optimistic locking version counter |
| `created_by_user_id` | `uuid` | NULL | — | FK + INDEX | FK → `users.id` |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

## Implementation Steps
1. Create `asset_status` ENUM type in PostgreSQL:
   ```php
   DB::statement("CREATE TYPE asset_status AS ENUM ('available', 'assigned', 'under_maintenance', 'retired', 'lost');");
   ```
2. Generate migration:
   ```bash
   docker compose exec app php artisan make:migration create_assets_table
   ```
3. Implement migration — use `DB::raw('gen_random_uuid()')` for `id` default:
   ```php
   $table->uuid('id')->default(DB::raw('gen_random_uuid()'))->primary();
   $table->string('asset_tag', 100)->unique();
   $table->string('serial_number', 255)->nullable()->unique();
   $table->string('name', 255);
   $table->text('description')->nullable();
   $table->uuid('asset_model_id')->nullable()->index();
   $table->uuid('location_id')->nullable()->index();
   $table->uuid('assigned_to_user_id')->nullable()->index();
   $table->addColumn('asset_status', 'status')->default('available')->index();
   $table->date('purchase_date')->nullable();
   $table->decimal('purchase_cost', 12, 2)->nullable();
   $table->date('warranty_expires_at')->nullable();
   $table->jsonb('metadata')->nullable()->default('{}');
   $table->integer('lock_version')->default(0)->nullable(false);
   $table->uuid('created_by_user_id')->nullable()->index();
   $table->timestampsTz();

   $table->foreign('asset_model_id')->references('id')->on('asset_models')->onDelete('set null');
   $table->foreign('location_id')->references('id')->on('locations')->onDelete('set null');
   $table->foreign('assigned_to_user_id')->references('id')->on('users')->onDelete('set null');
   $table->foreign('created_by_user_id')->references('id')->on('users')->onDelete('set null');
   ```
4. Add GIN index on metadata:
   ```php
   DB::statement("CREATE INDEX assets_metadata_gin ON assets USING GIN (metadata);");
   ```
5. Run migration:
   ```bash
   docker compose exec app php artisan migrate
   ```

## Acceptance Criteria
- `assets` table exists with all 17 columns.
- `asset_status` ENUM type exists in PostgreSQL.
- `asset_tag` has a UNIQUE constraint.
- `serial_number` has a UNIQUE constraint when not null.
- `lock_version` has a NOT NULL constraint with default `0`.
- `metadata` column type is `jsonb`.
- GIN index exists on `metadata`.
- `status` column defaults to `available`.
- All four foreign keys are present.

## Validation Commands
```bash
# Verify table structure
docker compose exec postgres psql -U laravel -d inventory -c "\d assets"

# Verify ENUM type
docker compose exec postgres psql -U laravel -d inventory -c "SELECT typname, enumlabel FROM pg_enum JOIN pg_type ON pg_enum.enumtypid = pg_type.oid WHERE typname='asset_status';"

# Verify GIN index
docker compose exec postgres psql -U laravel -d inventory -c "SELECT indexname, indexdef FROM pg_indexes WHERE tablename='assets' AND indexname LIKE '%gin%';"

# Verify lock_version NOT NULL with default 0
docker compose exec postgres psql -U laravel -d inventory -c "SELECT column_name, is_nullable, column_default FROM information_schema.columns WHERE table_name='assets' AND column_name='lock_version';"

# Verify foreign keys count (should be 4)
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM pg_constraint WHERE conrelid='assets'::regclass AND contype='f';"
```
