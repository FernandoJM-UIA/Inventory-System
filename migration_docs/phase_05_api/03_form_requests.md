# Task: Apply Form Requests for Validation

## Objective
Create Laravel Form Request classes for all mutating API endpoints to enforce strict input validation before controllers execute.

## Context
Form Requests centralize validation rules and authorization checks. Using them prevents raw `$request->all()` usage and guarantees that controllers only receive valid, sanitized data.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A
- Form Requests must return JSON error responses, not HTML (default for API routes)
- `lock_version` must be a required integer on all asset update requests

## Inputs
- Controllers (Phase 05 Task 02)
- Database schema (Phase 02)

## Expected Output
Form Request files under `app/Http/Requests/`:

| File | Used By | Required Fields |
|---|---|---|
| `StoreAssetRequest.php` | `AssetController::store()` | `name`, `asset_tag`, `status` |
| `UpdateAssetStatusRequest.php` | `AssetController::update()` | `status`, `lock_version` |
| `AssignAssetRequest.php` | `AssetController::assign()` | `user_id`, `lock_version` |
| `StoreUserRequest.php` | `UserController::store()` | `name`, `email`, `password` |
| `UpdateUserRequest.php` | `UserController::update()` | `name`, `email` |

## Required Schema (if database task)
N/A

## Implementation Steps
1. Generate form requests:
   ```bash
   docker compose exec app php artisan make:request StoreAssetRequest
   docker compose exec app php artisan make:request UpdateAssetStatusRequest
   docker compose exec app php artisan make:request AssignAssetRequest
   docker compose exec app php artisan make:request StoreUserRequest
   docker compose exec app php artisan make:request UpdateUserRequest
   ```
2. In each Form Request, set `authorize()` to `return true;` (authorization is handled in controllers via Gate).
3. For `UpdateAssetStatusRequest`, include `lock_version` as required integer:
   ```php
   public function rules(): array
   {
       return [
           'status'       => ['required', 'string', Rule::in(['available', 'assigned', 'under_maintenance', 'retired', 'lost'])],
           'lock_version' => ['required', 'integer', 'min:0'],
       ];
   }
   ```
4. For `StoreAssetRequest`, validate `asset_tag` uniqueness:
   ```php
   'asset_tag' => ['required', 'string', 'max:100', Rule::unique('assets', 'asset_tag')],
   ```

## Acceptance Criteria
- All 5 Form Request files exist under `app/Http/Requests/`.
- `UpdateAssetStatusRequest` requires `lock_version` as integer.
- `StoreAssetRequest` validates `asset_tag` for uniqueness against `assets` table.
- `AssignAssetRequest` validates `user_id` as a valid UUID that exists in the `users` table.
- Sending a request without required fields returns HTTP 422 with JSON error body.

## Validation Commands
```bash
# Verify form request files exist
ls backend/app/Http/Requests/

# Verify lock_version rule in UpdateAssetStatusRequest
grep "lock_version" backend/app/Http/Requests/UpdateAssetStatusRequest.php

# Verify unique rule in StoreAssetRequest
grep "unique" backend/app/Http/Requests/StoreAssetRequest.php

# Test 422 response
curl -s -o /dev/null -w "%{http_code}" -X POST http://localhost:8080/api/assets \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer VALID_TOKEN" \
  -d '{}'
```
