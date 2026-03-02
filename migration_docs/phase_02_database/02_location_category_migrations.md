# Task: Location & Category Migrations (Hierarchical)

## Objective
Create and run Laravel migrations for the `locations` and `categories` tables, both supporting self-referential parent-child hierarchy via a nullable `parent_id` foreign key.

## Context
The inventory system requires physical locations (buildings, floors, rooms) and asset categories (Electronics > Computers > Laptops) organized in trees of arbitrary depth. Both tables use the same adjacency list pattern with `parent_id` for hierarchical self-reference.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A (new tables)
- Primary keys: UUID via `pgcrypto` (`gen_random_uuid()`)
- Requires: `pgcrypto` extension enabled (Task 01)

## Inputs
- `pgcrypto` extension enabled (from Task 01)

## Expected Output
- `locations` table created in PostgreSQL
- `categories` table created in PostgreSQL
- Both support unlimited depth hierarchy via `parent_id`

## Required Schema (if database task)

### `locations` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `parent_id` | `uuid` | NULL | — | FK + INDEX | Self-referential. NULL = root node |
| `name` | `varchar(255)` | NOT NULL | — | — | Location name (e.g., "Building A") |
| `code` | `varchar(50)` | NULL | — | UNIQUE | Optional short code |
| `description` | `text` | NULL | — | — | |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

### `categories` table

| Column | Type | Nullable | Default | Indexed | Notes |
|---|---|---|---|---|---|
| `id` | `uuid` | NOT NULL | `gen_random_uuid()` | PRIMARY KEY | |
| `parent_id` | `uuid` | NULL | — | FK + INDEX | Self-referential. NULL = root node |
| `name` | `varchar(255)` | NOT NULL | — | — | Category name |
| `slug` | `varchar(255)` | NOT NULL | — | UNIQUE | URL-safe identifier |
| `description` | `text` | NULL | — | — | |
| `created_at` | `timestamptz` | NOT NULL | `now()` | — | |
| `updated_at` | `timestamptz` | NOT NULL | `now()` | — | |

## Implementation Steps
1. Generate two migration files:
   ```bash
   docker compose exec app php artisan make:migration create_locations_table
   docker compose exec app php artisan make:migration create_categories_table
   ```
2. Implement `locations` migration:
   ```php
   Schema::create('locations', function (Blueprint $table) {
       $table->uuid('id')->default(DB::raw('gen_random_uuid()'))->primary();
       $table->uuid('parent_id')->nullable()->index();
       $table->string('name', 255);
       $table->string('code', 50)->nullable()->unique();
       $table->text('description')->nullable();
       $table->timestampsTz();

       $table->foreign('parent_id')->references('id')->on('locations')->onDelete('restrict');
   });
   ```
3. Implement `categories` migration following the same pattern with `slug` instead of `code`.
4. Run both migrations:
   ```bash
   docker compose exec app php artisan migrate
   ```

## Acceptance Criteria
- `locations` table exists in PostgreSQL with all 7 columns.
- `categories` table exists in PostgreSQL with all 7 columns.
- `parent_id` in both tables has a foreign key referencing the same table.
- `locations.code` has a UNIQUE constraint.
- `categories.slug` has a UNIQUE constraint.
- Both `id` columns default to `gen_random_uuid()`.

## Validation Commands
```bash
# Verify tables exist
docker compose exec postgres psql -U laravel -d inventory -c "\dt locations categories"

# Verify locations columns
docker compose exec postgres psql -U laravel -d inventory -c "\d locations"

# Verify categories columns
docker compose exec postgres psql -U laravel -d inventory -c "\d categories"

# Verify UUID default on locations
docker compose exec postgres psql -U laravel -d inventory -c "SELECT column_default FROM information_schema.columns WHERE table_name='locations' AND column_name='id';"

# Verify foreign keys
docker compose exec postgres psql -U laravel -d inventory -c "SELECT conname, contype FROM pg_constraint WHERE conrelid='locations'::regclass;"
```
