# Task: Implement Eloquent Models

## Objective
Create all Eloquent Model classes for the domain entities: `User`, `Role`, `Permission`, `Asset`, `AssetModel`, `Manufacturer`, `Location`, `Category`, and `AssetHistoryLog`.

## Context
Eloquent Models are the ORM layer that communicates between the application logic and the database. They must precisely reflect the schema created in Phase 02, define all relationships, and apply appropriate casts and guarded/fillable protections.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A (new files)
- All models must use `HasUuids` trait (Laravel 11 built-in) to integrate with UUID primary keys.
- Do NOT use Laravel's default auto-incrementing integer key on any model.

## Inputs
- All Phase 02 tables and schema (Tasks 01–08)
- `app/Models/User.php` (default Laravel file — must be replaced, not extended)

## Expected Output
The following model files exist under `app/Models/`:

| File | Extends | Notes |
|---|---|---|
| `User.php` | `Authenticatable` | Replace default. Add `HasUuids`, `HasRoles` |
| `Role.php` | `Model` | |
| `Permission.php` | `Model` | |
| `Asset.php` | `Model` | Add `HasUuids` |
| `AssetModel.php` | `Model` | |
| `Manufacturer.php` | `Model` | |
| `Location.php` | `Model` | |
| `Category.php` | `Model` | |
| `AssetHistoryLog.php` | `Model` | Append-only — disable updates in model |

## Required Schema (if database task)
N/A — Models map to existing tables. See Phase 02 specs for schema.

## Implementation Steps
1. For each model, run:
   ```bash
   docker compose exec app php artisan make:model ModelName
   ```
2. For each model, set:
   - `$table` name (explicit, matches migration table name)
   - `protected $keyType = 'string'`
   - `public $incrementing = false`
   - `HasUuids` trait
   - Explicit `$fillable` array (never use `$guarded = []`)
   - Explicit `$casts` array
3. Define all relationships:
   - `User` hasMany `AssetHistoryLog`, belongsToMany `Role`
   - `Role` belongsToMany `Permission`, belongsToMany `User`
   - `Asset` belongsTo `AssetModel`, `Location`, `User` (assignedTo), belongsToMany `Tag` (⚠ REQUIRES HUMAN CONFIRMATION: is there a tags table?)
   - `AssetModel` belongsTo `Manufacturer`, `Category`
   - `Location` hasMany `Location` (children), belongsTo `Location` (parent)
   - `Category` hasMany `Category`, belongsTo `Category`
   - `AssetHistoryLog` belongsTo `Asset`, `User`
4. For `AssetHistoryLog`, override `save()` to throw exception if called as update:
   ```php
   public function save(array $options = []): bool
   {
       if (!$this->wasRecentlyCreated && $this->exists) {
           throw new \LogicException('AssetHistoryLog records are immutable and cannot be updated.');
       }
       return parent::save($options);
   }
   ```

## Acceptance Criteria
- All 9 model files exist under `app/Models/`.
- All models have `public $incrementing = false` and `protected $keyType = 'string'`.
- `Asset` model has an explicit `$fillable` array — not `$guarded = []`.
- `AssetHistoryLog::save()` throws `LogicException` when called as an update.
- `php artisan tinker` can instantiate each model without error.

## Validation Commands
```bash
# Verify all model files exist
ls backend/app/Models/

# Verify no $guarded = [] in Asset model
grep "\\\$guarded" backend/app/Models/Asset.php && echo "ERROR: guarded found" || echo "OK"

# Verify incrementing false on Asset
grep "incrementing" backend/app/Models/Asset.php

# Test model instantiation
docker compose exec app php artisan tinker --execute="echo get_class(new App\Models\Asset);"

# Test AssetHistoryLog immutability (should throw)
docker compose exec app php artisan tinker --execute="
\$log = App\Models\AssetHistoryLog::first();
if (\$log) { try { \$log->notes = 'test'; \$log->save(); echo 'ERROR: save succeeded'; } catch (\LogicException \$e) { echo 'OK: ' . \$e->getMessage(); } }
"
```
