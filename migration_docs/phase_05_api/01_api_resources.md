# Task: Create API Resources (JSON Response Formatting)

## Objective
Create Laravel API Resource classes that format Eloquent model data into consistent, versioned JSON responses for all API endpoints.

## Context
API Resources decouple the database shape from the API contract. They prevent accidental leakage of sensitive fields (e.g., `password`, `remember_token`) and ensure every response is consistently structured regardless of which controller generates it.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must never expose: `password`, `remember_token`, `lock_version`
- All resources must output `id` as string (UUID)

## Inputs
- All Eloquent models (Phase 03 Task 01)

## Expected Output
Resource files under `app/Http/Resources/`:

| File | Source Model | Notes |
|---|---|---|
| `AssetResource.php` | `Asset` | Include model, location, assigned user (shallow) |
| `AssetCollectionResource.php` | Collection | Paginated list of assets |
| `UserResource.php` | `User` | Never expose password or remember_token |
| `RoleResource.php` | `Role` | Include permissions list |
| `AssetHistoryLogResource.php` | `AssetHistoryLog` | |

## Required Schema (if database task)
N/A

## AssetResource Output Contract

```json
{
  "id": "uuid-string",
  "asset_tag": "A-001",
  "name": "MacBook Pro 16\"",
  "status": "assigned",
  "serial_number": "SN123456",
  "description": "...",
  "purchase_date": "2024-01-15",
  "purchase_cost": "2499.00",
  "warranty_expires_at": "2027-01-15",
  "lock_version": null,
  "model": { "id": "...", "name": "MacBook Pro", "manufacturer": { "id": "...", "name": "Apple" } },
  "location": { "id": "...", "name": "Building A > Room 101" },
  "assigned_to": { "id": "...", "name": "John Doe" },
  "created_at": "2024-01-15T10:30:00Z",
  "updated_at": "2024-01-15T10:30:00Z"
}
```

> ⚠ NOTE: `lock_version` must NOT be exposed in API responses. Set it to `null` in the resource or omit it.

## Implementation Steps
1. Generate resources:
   ```bash
   docker compose exec app php artisan make:resource AssetResource
   docker compose exec app php artisan make:resource AssetCollection --collection
   docker compose exec app php artisan make:resource UserResource
   docker compose exec app php artisan make:resource RoleResource
   docker compose exec app php artisan make:resource AssetHistoryLogResource
   ```
2. In `AssetResource::toArray()`, explicitly list all output fields. Do not use `parent::toArray()`.
3. Wrap related resources (model, location, user) using `whenLoaded()` to prevent N+1 queries.
4. In `UserResource`, explicitly exclude `password` and `remember_token` fields.

## Acceptance Criteria
- All 5 resource files exist under `app/Http/Resources/`.
- No resource exposes `password`, `remember_token`, or `lock_version`.
- `AssetResource` uses `whenLoaded()` for relationships.
- `AssetCollectionResource` wraps items in a `data` key with pagination metadata.

## Validation Commands
```bash
# Verify resource files exist
ls backend/app/Http/Resources/

# Verify no password field in UserResource
grep "password" backend/app/Http/Resources/UserResource.php && echo "ERROR: password exposed" || echo "OK"

# Verify lock_version not exposed in AssetResource
grep "lock_version" backend/app/Http/Resources/AssetResource.php && echo "WARNING: lock_version present" || echo "OK"

# Verify whenLoaded usage
grep "whenLoaded" backend/app/Http/Resources/AssetResource.php
```
