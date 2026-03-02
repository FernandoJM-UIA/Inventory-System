# Task: Create REST API Controllers

## Objective
Create REST API controllers for Assets, Users, and Asset History Logs, wiring them to Action classes and API Resources.

## Context
Controllers are thin orchestrators — they validate input (via Form Requests), invoke Action classes, and return API Resource responses. They contain no business logic.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A
- All controllers must use `$this->authorize()` before every mutating operation
- No direct `Asset::update()` calls — must use Action classes (Phase 03 Task 04)

## Inputs
- Action classes (Phase 03 Task 04)
- API Resources (Phase 05 Task 01)
- Sanctum middleware (Phase 04 Task 01)

## Expected Output
Controller files under `app/Http/Controllers/Api/`:

| File | Resource | Methods |
|---|---|---|
| `AssetController.php` | Asset | index, show, store, update (status), assign, destroy |
| `UserController.php` | User | index, show, store, update, destroy |
| `AssetHistoryLogController.php` | AssetHistoryLog | index (scoped to asset) |

## Required Schema (if database task)
N/A

## Implementation Steps
1. Generate controllers:
   ```bash
   docker compose exec app php artisan make:controller Api/AssetController --api
   docker compose exec app php artisan make:controller Api/UserController --api
   docker compose exec app php artisan make:controller Api/AssetHistoryLogController
   ```
2. In each mutating method:
   - Call `$this->authorize(Permission::X->value)` first
   - Accept a Form Request (not plain `Request`)
   - Delegate mutation to an Action class
   - Return an API Resource
3. In `AssetController::update()`, read `lock_version` from request and pass to `UpdateAssetStatusAction`.
4. Handle `OptimisticLockException` in `Handler.php` (already done in Phase 03 Task 02).

## Acceptance Criteria
- All 3 controller files exist.
- Every mutating method calls `$this->authorize()` before any data operation.
- No controller method calls `$model->update()` directly.
- `AssetController::update()` passes `lock_version` from request to action.

## Validation Commands
```bash
# Verify controller files
ls backend/app/Http/Controllers/Api/

# Verify no direct ->update() in asset controller
grep "->update(" backend/app/Http/Controllers/Api/AssetController.php && echo "WARNING" || echo "OK"

# Verify authorize() calls exist
grep "authorize" backend/app/Http/Controllers/Api/AssetController.php | wc -l

# Verify route list
docker compose exec app php artisan route:list | grep "api/assets"
```
