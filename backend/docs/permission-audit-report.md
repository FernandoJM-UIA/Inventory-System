# Permission Audit Report
**System**: Enterprise Asset Management — Hybrid RBAC
**Date**: 2026-04-13
**Status**: Bug identified, root cause confirmed, fix implemented (141 tests passing)

---

## 1. Role Breakdown

### Admin
**Role Permissions**: All (`*` wildcard) — picks up every permission in the DB
**Direct Permissions**: None seeded
**Scope Resolution**: `asset.view` → `scope='all'` (unrestricted)

### Supervisor
**Role Permissions**: `asset.change_status`, `asset.view.team`, `asset.history.view`,
`category.view`, `unit.view`, `location.view`, `level.view`, `building.view`,
`department.view`, `user.view.team`, `user.update.team`, `user.permission.override.team`,
`report.view.team`, `user.view.permissions`

**Direct Permissions**: None seeded by default (explicit `user_permissions` rows are optional overrides)
**Scope Resolution (post-fix)**: `asset.view.team` → `scope='team'`

### Employee
**Role Permissions**: `asset.view.own`, `asset.history.view.own`, `report.view.own`, `asset.request.return`
**Scope Resolution**: Default fallback → `scope='own'`

### Auditor
**Role Permissions**: `asset.view.own`, `asset.history.view`, `user.view`, department/building/level/location/category/unit/report view
**Scope for `changeStatus`**: Not applicable (no `asset.change_status` permission)

---

## 2. Scope Matrix

| Role | Action | Own | Team | All | Expected | Actual | Status |
|---|---|---|---|---|---|---|---|
| Admin | asset.view | ✅ | ✅ | ✅ | all | all | ✅ |
| Admin | asset.change_status | ✅ | ✅ | ✅ | all | all | ✅ |
| Admin | assignment (assigned) | any | any | any | any | any | ✅ |
| **Supervisor** | **asset.view** | ❌ | ✅ | ❌ | **team** | **team** | **✅ Fixed** |
| **Supervisor** | **asset.change_status** | ❌ | ✅ | ❌ | **team** | **team** | **✅ Fixed** |
| **Supervisor** | **assignment (assigned)** | ❌ | ✅ | ❌ | **team** | **team** | **✅ Fixed** |
| Supervisor | user.view | ❌ | ✅ | ❌ | team | team | ✅ |
| Supervisor | user.update | ❌ | ✅ | ❌ | team | team | ✅ |
| Employee | asset.view | ✅ | ❌ | ❌ | own | own | ✅ |
| Employee | asset.change_status | ❌ | ❌ | ❌ | none | 403 | ✅ |
| Auditor | asset.view | ✅ | ❌ | ❌ | own | own | ✅ |
| Auditor | user.view | ✅ | ✅ | ✅ | all | all | ✅ |

---

## 3. Assignment Capability Analysis

### Can Supervisor Assign To...?

| Target | Pre-Fix | Post-Fix |
|---|---|---|
| Self | ✅ (wrong) | ❌ (team scope, self is not a direct report) |
| Team member (manager_id = supervisor.id) | ❌ (bug!) | ✅ |
| External user | ❌ | ❌ |

### Layer That Blocked It

The bug was entirely in `AssetController::changeStatus()` lines 109-117.

- `FormRequest`: Not at fault — validation passed
- `getDirectPermissionMeta()`: Correct — returned `{scope: null}` (no row exists for seeded supervisor)
- `enforceAssigneeScopeGuard()`: Not at fault — received `scope='own'` and enforced correctly
- `Seeder`: Not at fault — correctly assigns `asset.view.team` to supervisor role
- **`AssetController` scope resolution**: ROOT CAUSE — ignored `asset.view.team` when computing scope

---

## 4. Root Cause

### Code-Level Reasoning

**Pre-fix (`AssetController::changeStatus`):**
```php
$meta  = getDirectPermissionMeta($actor, 'asset.change_status');
$scope = $meta['scope'] ?? 'own';   // null → 'own'

if ($actor->hasPermission('asset.view') && $meta['scope'] === null) {
    $scope = 'all';  // only admin escape hatch — not triggered for supervisor
}
// asset.view.team NEVER checked → supervisor stuck at 'own'
```

**Scope evaluation trace (pre-fix):**
```
Supervisor → meta={scope:null} → $scope='own'
           → hasPermission('asset.view')=false → skip
           → scope='own'
           → enforceAssigneeScopeGuard(teamMember, supervisor, 'own')
           → teamMember.id !== supervisor.id → 403 ❌
```

**Post-fix:**
```
Supervisor → meta={scope:null} → no explicit row → skip
           → hasPermission('asset.view')=false → skip
           → hasPermission('asset.view.team')=TRUE → scope='team'
           → enforceAssigneeScopeGuard(teamMember, supervisor, 'team')
           → teamMember.manager_id === supervisor.id → PASS → 200 ✅
```

---

## 5. Fix Recommendation (Implemented)

**Approach**: Infer scope from role asset-view capability when no direct-permission row exists.

**Priority order:**
1. `user_permissions.scope` explicitly set → use it
2. Role has `asset.view` → `'all'`
3. Role has `asset.view.team` → `'team'`
4. Default → `'own'`

**Why this approach:**
- `index()` already uses `asset.view.team` to determine visibility — `changeStatus()` now uses the same signal (consistency)
- No DB maintenance required — scope flows from role definition
- Explicit overrides still work via `user_permissions` rows

---

## 6. Risk Analysis

| Risk Type | Pre-Fix | Post-Fix |
|---|---|---|
| **Functional** (blocked workflow) | CRITICAL — supervisors cannot assign to team | Resolved |
| **Security** (over-permission) | MEDIUM — supervisors could self-assign any asset | Resolved — team scope blocks self-assignment |
| **Consistency** | HIGH — `index()` and `changeStatus()` used different signals for same scope | Resolved — both now use `asset.view.team` |
