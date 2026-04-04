# 05 — Permissions Extension Audit

## Current State Summary

### ✅ `user_permissions` Table
Already exists in `2026_04_02_100011_create_pivot_tables.php`. Schema includes:
- `id` (UUID PK)
- `user_id` FK → users
- `permission_id` FK → permissions
- `effect` ENUM(`allow`, `deny`) DEFAULT `allow`
- `valid_from`, `valid_until` (nullable timestampTz)
- `granted_by` FK nullable → users
- `timestamps`
- UNIQUE constraint on (`user_id`, `permission_id`) ✅
- CHECK constraint: `valid_until > valid_from` ✅

**Verdict:** Table is fully designed and already migrated. No new migration needed.

---

### ✅ `User.hasPermission()` — Current Resolution Logic
Defined in `app/Models/User.php`:
1. Checks `user_permissions` (direct overrides) with temporal validity
2. If override found → returns `effect === 'allow'`  
3. Falls back to role-based permissions via `user_roles → role_permissions`

**Verdict:** The `hasPermission()` method already implements hybrid RBAC (role + direct). The middleware (`CheckPermission`) delegates to this method — it is already correct.

---

### ⚠️ `Permission.php` — Missing `users()` Relationship
The `Permission` model has `roles()` but **no `users()` inverse** for direct-permission queries.

---

### ❌ Missing Permission Keys in Seeder
`PermissionSeeder` is missing:
| Code | Description |
|---|---|
| `user.permission.grant` | Grant direct permissions to a user |
| `user.permission.revoke` | Revoke direct permissions from a user |
| `user.view.permissions` | View a user's permission breakdown |

(`user.assign.manager` already exists as `user.assign.manager` ✅)

---

### ❌ No API Endpoints for User Permissions
Routes for:
- `POST /api/users/{id}/permissions`
- `DELETE /api/users/{id}/permissions`
- `GET /api/users/{id}/permissions`

do not exist.

---

### ❌ No `UserPermissionController`
No controller handles direct permission assignment/revocation APIs.

---

### ⚠️ Supervisor User Creation — Partial
`UserController@store` creates users but does **not** enforce:
- `manager_id = supervisor.id` auto-assignment
- Role restriction (Supervisor cannot create Admin/Supervisor roles)

---

### ❌ Missing Tests
| Test File | Status |
|---|---|
| `UserPermissionTest.php` | Missing |
| `SupervisorUserCreationTest.php` | Missing |
| `UserPermissionApiTest.php` | Missing |
| `PermissionWorkflowTest.php` | Missing |

---

## Implementation Plan (Phase 2–6)

| Phase | Task |
|---|---|
| 2 | Add `users()` to `Permission.php` |
| 3 | Add new permission codes to `PermissionSeeder` + re-seed |
| 4 | Build `UserPermissionController` + `UserPermissionService` |
| 5 | Register permission API routes |
| 6 | Enforce Supervisor creation rules in `UserController@store` |
| 7 | Create 4 test files |
| 8 | Run full suite, document results |
