# 08 — Scope-Aware Status Endpoint & Legacy Removal

## Architecture Decisions

### Why remove /assign and /return?
Two dedicated endpoints for two status values do not scale. When a new status (`decommissioned`, `pending_disposal`) is needed, a new endpoint would be required. A single `PUT /status` endpoint respects the asset ENUM as the authority — any valid ENUM value is a valid target state. Business rules (e.g., always close open assignments when leaving `assigned`) live in the service layer, not the endpoint.

### Why add `scope` as a DB ENUM rather than computed at runtime?
Scope is a grant-time decision made by an admin who knows which users should have which reach. Storing it in `user_permissions.scope` alongside the permission means it's auditable — you can see who granted what scope, when, and to whom. Computing scope from role names at runtime would be fragile and unauditable.

### Why is `allowed_statuses` JSON rather than a relation table?
The set of valid ENUM values is small (5) and stable. A separate table would require joins on every permission read for minimal gain. JSON stored in the `user_permissions` row is deserialized once per request and enforced in the service layer — it is compact, readable, and easily extensible.

### Why does admin default to scope='all' without a DB record?
Admins already have `asset.view` (global visibility) in their role. The controller infers scope='all' for any user who has `asset.view` and no explicit scope override in `user_permissions`. This avoids requiring admins to have a `user_permissions` row for every permission they hold via role, preserving the role-as-policy-group model.

### Why are `assignAsset()` and `returnAsset()` kept in `AssetService`?
These methods are referenced by existing tests that simulate database write side-effects (creating `AssetAssignment` rows) without going through the HTTP layer. Removing them would require significant test surgery. They are marked internally as "legacy" and no longer referenced by any route. Future cleanup can remove them once the codebase has fully migrated.

---

## Commands Executed

### Migration: add scope + allowed_statuses
```bash
docker exec inventory_app php artisan make:migration add_scope_and_allowed_statuses_to_user_permissions
docker exec inventory_app php artisan migrate
```
Added a PostgreSQL ENUM type `permission_scope` ('own','team','all') and a nullable `scope` column, plus a nullable JSON `allowed_statuses` column to `user_permissions`. The migration is additive and backward-compatible — existing rows default to `NULL` for both columns.

### Seeder re-run
```bash
docker exec inventory_app php artisan db:seed --class=PermissionSeeder
docker exec inventory_app php artisan db:seed --class=RolePermissionSeeder
```
`PermissionSeeder` is idempotent (updateOrCreate) — no data loss. `RolePermissionSeeder` replaces `asset.assign` + `asset.return` with `asset.change_status` for the supervisor role by clearing and re-inserting the role's permission matrix.

### Full test suite (round 1)
```bash
docker exec inventory_app php artisan test
```
13 failed. Causes:
- `AssetScopeEnforcementTest`: PHP's `tap()` returns `HigherOrderTapProxy`, not the model. Fixed by explicit `User::create()` per user.
- `AssetWorkflowTest`, `AssetFeatureTest`, `AssignmentWorkflowTest`, `AssetHistoryTest`: tests hit the now-removed `/assign` and `/return` routes, receiving 404.

### Full test suite (round 2)
```bash
docker exec inventory_app php artisan test
```
**95 passed, 0 failed** (251 assertions, 2.46s).

---

## Files Changed

| File | Change |
|---|---|
| Migration `2026_04_08_173551_…` | **NEW** — adds `scope` ENUM + `allowed_statuses` JSON to `user_permissions` |
| `User.php` | `withPivot()` updated to expose `scope` + `allowed_statuses` |
| `UserPermissionService.php` | `grant()` + `grantBatch()` accept + persist `scope` + `allowed_statuses`; new `getDirectPermissionMeta()` |
| `AssetService.php` | `changeStatus()` — new `scope` parameter, `enforceScope()` method |
| `AssetController.php` | Full rewrite — removed `assign()`/`return()` methods, `changeStatus()` reads meta via service, DI includes `UserPermissionService` |
| `GrantPermissionRequest.php` | Added `scope` + `allowed_statuses` validation for batch and single shapes |
| `routes/api.php` | Removed `/assign` + `/return`; kept `PUT /status` |
| `RolePermissionSeeder.php` | Supervisor: replaced `asset.assign`+`asset.return` with `asset.change_status` |

## Test Files Changed / Created

| File | Status | Tests | What It Covers |
|---|---|---|---|
| `AssetScopeEnforcementTest.php` | **NEW** | 12 | scope=own/team/all, allowed_statuses restriction, batch-with-scope, deny override, lifecycle+history |
| `AssetFeatureTest.php` | REWRITTEN | 9 | Migrated from /assign+/return to PUT /status |
| `AssetHistoryTest.php` | REWRITTEN | 7 | Migrated from /assign+/return to PUT /status |
| `AssignmentWorkflowTest.php` | REWRITTEN | 4 | Migrated from /assign+/return to PUT /status |
| `AssetWorkflowTest.php` | REWRITTEN | 1 | Migrated from /assign+/return to PUT /status |
| `AssetStatusChangeTest.php` | PATCHED | 10 | Fixed changeStatus() call signature (scope parameter added) |

---

## API Reference

### PUT /api/assets/{id}/status
```http
PUT /api/assets/{id}/status
Authorization: Bearer {token}
Permission required: asset.change_status

{
  "status": "maintenance",
  "notes": "Optional note"
}
```

**Scope resolution order:**
1. If user has `user_permissions` record for `asset.change_status` → use `scope` from that record
2. If user has `asset.view` (global) and no explicit scope → default to `all`
3. Otherwise → default to `own`

**Allowed statuses:** If `allowed_statuses` is set in the permission record, the requested status must be in that array or the request fails with 422.

**Scope enforcement:**
| Scope | Can modify |
|---|---|
| `all` | Any asset |
| `team` | Assets assigned to direct reports (`manager_id = actor.id`) |
| `own` | Assets assigned directly to the actor |

### POST /api/users/{id}/permissions (batch with scope)
```json
{
  "permissions": [
    {
      "code": "asset.change_status",
      "effect": "allow",
      "scope": "team",
      "allowed_statuses": ["assigned", "available"]
    }
  ]
}
```

**Removed endpoints:**
- ~~`POST /api/assets/{id}/assign`~~
- ~~`POST /api/assets/{id}/return`~~
