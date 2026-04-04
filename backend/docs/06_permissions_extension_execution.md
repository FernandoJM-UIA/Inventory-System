# 06 — Permissions Extension Execution Log

## Architecture Decisions

### Why hybrid RBAC (role + direct permissions)?
Role-based permissions grant access to entire groups efficiently. Direct permissions handle exceptions — temporary escalations (e.g., an employee covering for a sick manager) or targeted restrictions. Modifying roles for every exception destroys clean RBAC semantics. The hybrid model keeps roles stable and lets the permission layer absorb exceptions cleanly.

### Why `updateOrInsert` instead of `attach`?
`user_permissions` has a UNIQUE constraint on `(user_id, permission_id)`. Laravel's `attach()` will throw on duplicate. `updateOrInsert` is idempotent and handles re-grant (e.g., extending validity dates) without errors.

### Why no new migration?
`user_permissions` already existed with `effect`, `valid_from`, `valid_until`, `granted_by`, timestamps, UUID PK, UNIQUE constraint, and a date-range CHECK. Nothing structural was missing.

### Why `UserPermissionService` instead of controller logic?
The permission-resolution query (role perms + direct perms + deny overrides) is complex. Keeping it in a Service makes it unit-testable and reusable (e.g., future queue jobs that check permissions).

---

## Commands Executed

### 1 — Seeder re-run
```bash
docker exec inventory_app php artisan db:seed --class=PermissionSeeder
```
**Purpose:** Insert three new permission codes (`user.permission.grant`, `user.permission.revoke`, `user.view.permissions`) via `updateOrCreate` (idempotent).
**Result:** Success.

### 2 — Full test suite (round 1)
```bash
docker exec inventory_app php artisan test
```
**Result:** `59 passed, 6 failed`.
- **Cause A:** `Role::users()` undefined → crash in `UserPermissionService::getPermissions()`.
- **Cause B:** `SupervisorUserCreationTest` — role check block fired after null-guard, test sends `role: 'admin'` which was reaching DB creation.

### 3 — Bug fixes applied
- Added `users()` to `Role.php`
- Reordered supervisor role-restriction check (block FIRST, then set manager_id)
- Added `role` as `nullable|string` to `StoreUserRequest` so it passes validation for the restriction check

### 4 — Full test suite (round 2)
```bash
docker exec inventory_app php artisan test
```
**Result:** ✅ `65 passed, 0 failed` (197 assertions, 1.64s).

---

## Files Changed This Session

| File | Change |
|---|---|
| `Permission.php` | Added `users()` inverse relationship |
| `Role.php` | Added `users()` relationship |
| `PermissionSeeder.php` | Added 3 new permission codes |
| `StoreUserRequest.php` | Added nullable `role` field for Supervisor restriction check |
| `UserController.php` | `store()` — Supervisor scope enforcement (role block + manager_id force) |
| `routes/api.php` | Added 3 user-permission routes + cleaned up imports |
| **NEW** `UserPermissionService.php` | Hybrid RBAC resolution, grant, revoke |
| **NEW** `UserPermissionController.php` | Thin controller delegating to service |
| **NEW** `GrantPermissionRequest.php` | FormRequest for grant endpoint |
| **NEW** `RevokePermissionRequest.php` | FormRequest for revoke endpoint |
| **NEW** `tests/Feature/UserPermissionTest.php` | 5 unit-style tests for hybrid RBAC model |
| **NEW** `tests/Feature/SupervisorUserCreationTest.php` | 4 tests for Supervisor creation rules |
| **NEW** `tests/Feature/UserPermissionApiTest.php` | 5 API endpoint tests |
| **NEW** `tests/Feature/PermissionWorkflowTest.php` | 1 full lifecycle integration test |

---

## Test Coverage Summary

| Test File | Tests | What It Validates |
|---|---|---|
| `UserPermissionTest` | 5 | Grant, revoke, merge, deny override, duplicate prevention |
| `SupervisorUserCreationTest` | 4 | Auto manager_id, ignored override, blocked admin/supervisor roles |
| `UserPermissionApiTest` | 5 | GET/POST/DELETE permission endpoints, unauthorized blocks |
| `PermissionWorkflowTest` | 1 | Full lifecycle: denied → granted → allowed → revoked → denied |
