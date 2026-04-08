# 07 — Batch Permissions & Asset Status Change — Execution Log

## Architecture Decisions

### Why `normalizedPermissions()` on the FormRequest instead of conditional logic in the controller?
The FormRequest already owns validation. Normalization belongs there too — it makes the controller oblivious to whether the caller sent one permission or fifty. The controller always calls `grantBatch()` with a uniform array.

### Why keep the legacy `permission_code` shape in `GrantPermissionRequest`?
Any Flutter client already using the single-permission API should not break. `required_without:permissions` on `permission_code` ensures the validator accepts both shapes without ambiguity, and `normalizedPermissions()` converts either shape into the same internal structure.

### Why `grantBatch()` wraps the entire batch in one DB transaction?
An array of ten permissions must either all succeed or all fail. A partial grant would leave the RBAC state inconsistent. Single-transaction atomicity is the correct guarantee.

### Why `PUT /api/assets/{id}/status` instead of extending assign/return?
A single status endpoint scales to any future status (`decommissioned`, `pending_disposal`) without adding new routes. Assign and return remain available as named actions for clients that carry business-semantic intent (e.g., triggering notifications), but they now delegate through the same `changeStatus()` internally.

### Why does `changeStatus()` close open assignments?
An asset transitioning out of `assigned` without closing its `AssetAssignment` row would corrupt return history and violate the FK-based tracking. Explicit closure inside the transaction ensures the audit trail stays consistent even when status is changed through the new endpoint rather than the legacy `return` endpoint.

### Why is `allowed_statuses` at the service layer, not the route middleware?
Status restrictions are user-specific, not route-specific. Two admins calling the same endpoint might have different allowed transitions based on their direct-permission metadata. The service layer is the correct place to enforce per-user business rules.

---

## Commands Executed

### Re-seed permissions
```bash
docker exec inventory_app php artisan db:seed --class=PermissionSeeder
```
Added `asset.change_status` to the permissions table via idempotent `updateOrCreate`. No data loss to existing rows.

### Full test suite
```bash
docker exec inventory_app php artisan test
```
First run: **83 passed, 0 failed** (236 assertions, 2.57s). No regressions against the 65 pre-existing tests.

---

## Files Changed

| File | Change |
|---|---|
| `GrantPermissionRequest.php` | Replaced single-permission validation with batch-aware validation + `normalizedPermissions()` helper |
| `UserPermissionService.php` | Added `grantBatch()` — atomic multi-permission upsert |
| `UserPermissionController.php` | `grant()` now delegates to `grantBatch()` via normalized input |
| `ChangeAssetStatusRequest.php` | **NEW** — validates `status` against the PostgreSQL ENUM values |
| `AssetService.php` | Added `changeStatus()` — unified transition method with assignment closure + `allowed_statuses` check |
| `AssetController.php` | Added `changeStatus()` action + `resolveAllowedStatuses()` helper; imported new FormRequest |
| `PermissionSeeder.php` | Added `asset.change_status` permission code |
| `routes/api.php` | Registered `PUT /api/assets/{asset}/status` |

---

## New Test Files

| File | Tests | What Is Verified |
|---|---|---|
| `BatchPermissionTest.php` | 8 | Batch grant, deny overrides, legacy shape, duplicates, future/expired validity, Supervisor scoping |
| `AssetStatusChangeTest.php` | 10 | Valid transitions, same-status 422, invalid ENUM 422, history log entry, assignment closure, 403 guard, service `allowed_statuses` restriction |

---

## API Reference

### Batch Permission Grant
```http
POST /api/users/{id}/permissions
Authorization: Bearer {token}
Permission required: user.permission.grant

{
  "permissions": [
    {"code": "asset.assign", "effect": "allow"},
    {"code": "asset.return", "effect": "deny", "valid_until": "2026-12-31T00:00:00Z"}
  ]
}
```

Legacy single-permission shape (still supported):
```http
{
  "permission_code": "asset.assign",
  "effect": "allow"
}
```

---

### Asset Status Change
```http
PUT /api/assets/{id}/status
Authorization: Bearer {token}
Permission required: asset.change_status

{
  "status": "maintenance",
  "notes": "Annual servicing"
}
```

Allowed status values: `available`, `assigned`, `maintenance`, `lost`, `writtenOff`

Response always includes the refreshed asset resource with current status and metadata.
