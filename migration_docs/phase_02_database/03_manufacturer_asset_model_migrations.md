# Task: Manufacturer & Asset Model Migrations

## Objective
Create and run Laravel migrations for the `manufacturers` and `asset_models` tables. `asset_models` has a foreign key to `manufacturers`.

## Context
Separating manufacturer and model data into normalized tables prevents duplication and enables structured reporting — e.g., "All Cisco switches" or "All assets from manufacturer X". This is a prerequisite for the core assets table.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A (new tables)
- Primary keys: UUID via `pgcrypto`
- Requires: `pgcrypto` extension enabled (Task 01)

## Inputs
- `pgcrypto` extension enabled (Task 01)

## Expected Output
- `manufacturers` table created in PostgreSQL
- `asset_models` table created with FK to `manufacturers`

## Required Schema (if database task)

### `manufacturers` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `name` | `varchar(255)` | NOT NULL | — | UNIQUE | e.g., "Cisco", "HP" |
| `website` | `varchar(255)` | NULL | — | — | |
| `support_contact` | `varchar(255)` | NULL | — | — | |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

### `asset_models` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `manufacturer_id` | `uuid` | NOT NULL | — | FK + INDEX | FK → `manufacturers.id` |
| `category_id` | `uuid` | NULL | — | FK + INDEX | FK → `categories.id` ⚠ REQUIRES HUMAN CONFIRMATION: should this be nullable? |
| `name` | `varchar(255)` | NOT NULL | — | — | Model name, e.g. "Catalyst 9300" |
| `model_number` | `varchar(100)` | NULL | — | — | |
| `specifications` | `jsonb` | NULL | — | GIN INDEX | Flexible spec storage |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

## Implementation Steps
1. Generate migrations:
   ```bash
   docker compose exec app php artisan make:migration create_manufacturers_table
   docker compose exec app php artisan make:migration create_asset_models_table
   ```
2. Implement `manufacturers` migration with UUID primary key and UNIQUE name.
3. Implement `asset_models` migration with FKs to `manufacturers` and `categories`.
4. Add GIN index on `specifications` jsonb column:
   ```php
   DB::statement("CREATE INDEX asset_models_specifications_gin ON asset_models USING GIN (specifications);");
   ```
5. Run migrations:
   ```bash
   docker compose exec app php artisan migrate
   ```

## Acceptance Criteria
- `manufacturers` table exists with 6 columns.
- `asset_models` table exists with 8 columns.
- `manufacturers.name` has a UNIQUE constraint.
- `asset_models.manufacturer_id` is a NOT NULL FK to `manufacturers.id`.
- `asset_models.specifications` column is type `jsonb`.
- GIN index exists on `asset_models.specifications`.

## Validation Commands
```bash
# Verify tables
docker compose exec postgres psql -U laravel -d inventory -c "\d manufacturers"
docker compose exec postgres psql -U laravel -d inventory -c "\d asset_models"

# Verify GIN index
docker compose exec postgres psql -U laravel -d inventory -c "SELECT indexname, indexdef FROM pg_indexes WHERE tablename='asset_models' AND indexname LIKE '%gin%';"

# Verify NOT NULL on manufacturer_id
docker compose exec postgres psql -U laravel -d inventory -c "SELECT is_nullable FROM information_schema.columns WHERE table_name='asset_models' AND column_name='manufacturer_id';"
```
