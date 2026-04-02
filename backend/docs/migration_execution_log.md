# 🚀 Migration Execution Log: University Inventory System

This log documents the exact command sequence and explanations required to scaffold the production-ready migration layer within our Dockerized PostgreSQL/Laravel environment.

## Section 1: Migration Creation Commands & Implementation Notes

Run these commands strictly in this order inside the terminal. The code implementations for each file are provided separately.

### 0. PostgreSQL Extensions
```bash
docker exec -it app php artisan make:migration enable_pgcrypto_extension
```
- **Why**: Required to execute `gen_random_uuid()` at the database layer. This ensures absolute uniqueness natively instead of relying on PHP string generation prior to insertion.

### 1. Organizational Structure (Hierarchy)
```bash
docker exec -it app php artisan make:migration create_departments_table
docker exec -it app php artisan make:migration create_buildings_table
docker exec -it app php artisan make:migration create_levels_table
docker exec -it app php artisan make:migration create_locations_table
```
- **Design Decisions**: Strictly models physical organization. Separate tables prevent deep JSON nesting and allow fast spatial queries.
- **Constraints**: Uses `$table->foreignIdFor()->restrictOnDelete()` everywhere. A `department` cannot be deleted if a `building` exists.

### 2. Users Layer
```bash
docker exec -it app php artisan make:migration create_users_table
```
- **Design Decisions**: Implements the `manager_id` self-referencing foreign key for hierarchical data filtering. Includes `password` and `must_change_password` for native Authentication gaps.
- **Constraints**: Uses `softDeletes()` to prevent audit-trail breakdown. `employee_number` is naturally unique.

### 3. Role-Based Access Control (RBAC)
```bash
docker exec -it app php artisan make:migration create_roles_table
docker exec -it app php artisan make:migration create_permissions_table
```
- **Design Decisions**: Abstract capability tracking separate from the user hierarchy.

### 4. Asset Properties
```bash
docker exec -it app php artisan make:migration create_categories_table
docker exec -it app php artisan make:migration create_units_of_measure_table
```

### 5. Core Assets Table
```bash
docker exec -it app php artisan make:migration create_assets_table
```
- **Design Decisions**: Defines physical items. Core identifying string columns (`serial_number`, `uia_number`) are **NOT** database generated (`->nullable()` for serial, `->unique()` for both). They must be supplied by external input. Note: `assigned_to` was explicitly dropped here to force assignment history bridging.
- **Enums**: Utilizes `$table->enum('status', [...])` to heavily restrict status variants.

### 6. Pivot Tables & Temp Overrides Layer
```bash
docker exec -it app php artisan make:migration create_rbac_pivot_tables
```
- **Design Decisions**: Groups `role_permissions`, `user_roles`, and `user_permissions` (temporal overrides) into one migration since they bind the structure together.
- **Constraints**: Uses `cascadeOnDelete()` for pivots, except `user_permissions.granted_by` which uses `nullOnDelete()`. Includes table-level `unique()` constraints.

### 7. Immutable Audit Trail
```bash
docker exec -it app php artisan make:migration create_asset_history_logs_table
```
- **Design Decisions**: Records every mutation against `assets`. 
- **Constraints**: Foreign keys against `users` (`performed_by`, `target_user`) use `restrictOnDelete()`. If an audit log exists for a user, that user CANNOT be hard-deleted from the database (forcing adherence to `softDeletes()`).

### 8. Asset Assignments tracking
```bash
docker exec -it app php artisan make:migration create_asset_assignments_table
```
- **Design Decisions**: Bridges the `assets` and `users` to provide a full chronological assignment history rather than a single `assets.assigned_to` foreign key.

---

## Section 3: Migration Execution

Once all the generated migration files have been updated with their corresponding PHP schema logics, run the migrating command:

```bash
docker exec -it app php artisan migrate
```

- **What Happens Internally**: Laravel sweeps the `database/migrations` directory in chronological order, translating the OOP PHP blueprints into raw PostgreSQL DDL blocks and executing them.
- **Why Order Matters**: PostgreSQL will strictly reject a migration trying to place a foreign key to a table that does not exist yet. `departments` must exist before `buildings`, and `assets` must exist before `asset_history_logs`.

---

## Section 4: Troubleshooting

### Common Errors

1. **`SQLSTATE[42704]: Undefined object: type "uuid"` or similar `gen_random_uuid()` failure**
   - **Fix**: You forgot to migrate the `pgcrypto` extension first. Rollback, ensure the extension migration is at the top of the stack, and re-run.
   
2. **`SQLSTATE[23503]: Foreign key constraint violation` when rolling back (`migrate:rollback`)**
   - **Fix**: Ensure your `down()` methods in your migrations drop tables in the exact **REVERSE** order of the `up()` methods. Alternatively, disable FK checks temporarily inside the `down()` block (not recommended but feasible).

3. **`SQLSTATE[42P07]: relation "users" already exists`**
   - **Fix**: Laravel 11 ships with default migrations. If you generated a new `create_users_table` you have duplicates. Delete the old default `0001_01_...` files or modify them instead of generating new ones.

---

## Section 5: Fixes Applied (Refactoring for PostgreSQL Strict Mode)

We instituted critical fixes to the migration layer to align with deep PostgreSQL best practices and constraints required by the business:

1. **Removed `constrained()` in favor of Explicit FKs**: Laravel's `constrained()` guesses column names and table names. In a complex schema, this can cause hidden failures or sub-optimal index names across relations. We explicitly define `$table->foreignUuid('col')->references('id')->on('table')->restrictOnDelete()` for deterministic integrity mapping.
2. **PostgreSQL-Safe ENUMs**: Standard Laravel `$table->enum()` mapping can be destructive or complex on PostgreSQL during incremental migrations. We swapped this logic out to use raw `DB::statement("ALTER TABLE ... ADD COLUMN ... asset_status_enum DEFAULT 'available'")` ensuring true Postgres enumerations natively are mapped to new columns automatically.
3. **Missing Indexes Added (B-Tree)**: 
   - Soft deletes (`deleted_at` across `users`, `assets`)
   - High-volume relational lookups (`email`, `status`, `assigned_to`, `category_id`, `location_id`, `department_id`)
   - Composite mapping (`['user_id', 'permission_id']`)
   - Audit filtering (`created_at`, `['asset_id', 'created_at']`)
4. **CHECK Constraints added to Temporal Logic**:
   - We added `CHECK (valid_until IS NULL OR valid_until > valid_from)` directly onto the PostgreSQL layer for `user_permissions` via raw SQL. This prevents software tier validation bypasses from corrupting our RBAC hierarchy's datetime logic.
5. **Composite Uniqueness**: Added strict spatial composite unique keys `['department_id', 'name']`, `['building_id', 'name']`, `['level_id', 'name']` ensuring duplicate locations physically cannot exist in the same nested parent.
6. **Email Optimization**: We injected a `LOWER(email)` functional index directly via `DB::statement("CREATE UNIQUE INDEX users_email_lower_unique ON users (LOWER(email))")` optimizing authentication constraints structurally.

---

## Section 6: Gap Analysis Structural Fixes (Enterprise Behavior Matching)

We audited the schema against real-world University workflows and injected necessary behavioral capabilities:

1. **Native Authentication Injected**: Added `password` and `must_change_password` (default: true) to the `users` table to enforce secure login workflows and mandatory credential rotation sequences on the frontend.
2. **Normalized Assignment Ledger**: Discarded `assigned_to` caching from the `assets` table. Created `asset_assignments_table` utilizing `assigned_at` and `returned_at` (nullable). By forcing the ledger, the database achieves a strict paper-trail of lifecycle custody rather than a destructive continuous overwrite.
3. **Database-Level Constraint Engine (Active Assignments)**: Added a PostgreSQL Partial Unique Index `CREATE UNIQUE INDEX unique_active_asset_assignment ON asset_assignments (asset_id) WHERE returned_at IS NULL` to mathematically block any asset from having more than one active custody state.
4. **Database-Level Synchronization Automaton (Triggers)**: Added a native PostgreSQL Trigger `sync_asset_status_on_assignment()` that actively listens for `INSERT` or `UPDATE` events on `asset_assignments` and automatically updates the parent `assets.status` (e.g. flipping it to `assigned` or back to `available`) to guarantee dashboards never drift from ledger truth.
