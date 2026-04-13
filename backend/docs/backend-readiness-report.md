# Backend Readiness Report — Pre-Flutter Integration
**System**: Enterprise Asset Management API
**Date**: 2026-04-13
**Tests**: 141 passing, 0 failing

---

## 1. API Consistency

### Response Structure
All endpoints use the `ApiResponse` trait returning:
```json
{
  "success": true|false,
  "message": "...",
  "data": { ... }
}
```
✅ Consistent across all endpoints.

### Error Format
```json
{ "success": false, "message": "Forbidden" }   // 403
{ "success": false, "message": "..." }          // 422
```
✅ Consistent.

### Pagination Format
Collection endpoints return:
```json
{
  "data": {
    "data": [...],
    "current_page": 1,
    "last_page": N,
    "per_page": 15,
    "total": N
  }
}
```
⚠️ **Flutter gap**: Nested `data.data` requires two-level access. Flutter models must handle `response['data']['data']`.

### Resource Structure Issues

| Resource | Issue | Impact |
|---|---|---|
| `UserResource` | Uses `parent::toArray()` — exposes ALL model fields including internal FK IDs | MEDIUM — leaks `department_id`, `manager_id`, `building_id` as raw UUIDs without nested objects |
| `AssetResource` | Correct — nested objects for category, location, unit | ✅ |
| History response | Inline array (not a Resource class) — format change risk | LOW |

---

## 2. Endpoint Completeness

### Asset CRUD
| Endpoint | Status | Notes |
|---|---|---|
| `GET /api/assets` | ✅ | Paginated, scoped |
| `GET /api/assets/{id}` | ✅ | Loads category/location/unitOfMeasure |
| `POST /api/assets` | ✅ | Validated |
| `PUT /api/assets/{id}` | ✅ | Full update |
| `DELETE /api/assets/{id}` | ❌ MISSING | No delete endpoint |
| `PUT /api/assets/{id}/status` | ✅ | Context-aware |
| `GET /api/assets/{id}/history` | ✅ | Scoped |

### User CRUD
| Endpoint | Status |
|---|---|
| `GET /api/users` | ✅ |
| `GET /api/users/{id}` | ✅ |
| `POST /api/users` | ✅ |
| `PUT /api/users/{id}` | ✅ |
| `DELETE /api/users/{id}` | ✅ |

### Permission Management
| Endpoint | Status |
|---|---|
| `GET /api/users/{id}/permissions` | ✅ |
| `POST /api/users/{id}/permissions` | ✅ |
| `DELETE /api/users/{id}/permissions` | ✅ |

### Missing Endpoints (Flutter blockers)
| Missing | Priority | Notes |
|---|---|---|
| `DELETE /api/assets/{id}` | HIGH | No way to remove assets |
| `GET /api/assets/{id}/assignments` | MEDIUM | Flutter cannot list assignment history separately |
| `GET /api/users/{id}/assets` | MEDIUM | Cannot see which assets a user currently holds |
| `POST /api/auth/logout` | HIGH | Sanctum token revocation needed |
| `GET /api/auth/me` | MEDIUM | `/api/user` exists but uses implicit structure |
| `GET /api/categories`, `GET /api/locations`, etc. | HIGH | Flutter needs dropdowns for create/edit forms |
| `POST/PUT/DELETE /api/categories` | CRU endpoints for lookup tables | HIGH— forms need CRUD |

---

## 3. Missing Backend Features

### Unused Permissions
| Permission | Status | Recommendation |
|---|---|---|
| `asset.request.return` | ❌ No endpoint | Implement `POST /api/assets/{id}/return-request` OR remove |
| `user.assign.manager` | ❌ Not enforced | Add manager-assignment logic to `UserController::update()` OR remove |
| `role.create`, `role.update`, `role.delete`, `role.assign` | ❌ No routes | Add role management endpoints OR restrict seeder-only |
| `permission.create`, `permission.update`, `permission.delete` | ❌ No routes | Add permission management endpoints |
| `report.view`, `report.view.team`, `report.view.own`, `report.export` | ❌ No endpoints | Implement reporting OR remove |

### Missing Lookup Table Endpoints
The Flutter app needs to populate dropdowns. None of these have routes:
- `GET/POST/PUT/DELETE /api/categories`
- `GET/POST/PUT/DELETE /api/locations`
- `GET/POST/PUT/DELETE /api/units`
- `GET/POST/PUT/DELETE /api/buildings`
- `GET/POST/PUT/DELETE /api/levels`
- `GET/POST/PUT/DELETE /api/departments`

---

## 4. Data Integrity

### Assignment Consistency ✅
- Active assignments: `asset_assignments WHERE returned_at IS NULL`
- History logs: written on every status change
- Notes: now persisted in both `asset_assignments.notes` and `asset_history_logs.notes`

### Missing DB Constraint ⚠️
```sql
-- Missing: partial unique index to prevent race-condition duplicate active assignments
CREATE UNIQUE INDEX unique_active_assignment ON asset_assignments (asset_id) WHERE returned_at IS NULL;
```
This is critical for production — concurrent requests could create two active assignment rows.

### Soft Delete Handling ⚠️
- `User` model uses `SoftDeletes` ✅
- `Asset` model uses `SoftDeletes` ✅
- **Gap**: When a user is soft-deleted, their open `AssetAssignment` records are NOT automatically closed. The asset remains "assigned" to a ghost user.

### History Log Integrity ✅
- Every `changeStatus()` call writes a `status_changed` log
- Notes and metadata (previous_status, new_status, assigned_to) are stored
- Logs are append-only (no soft delete on history)

---

## 5. Performance Risks

### N+1 Queries on hasPermission()
`User::hasPermission()` runs **2 queries per permission check**:
1. Direct permissions lookup (`user_permissions` JOIN)
2. Role permissions lookup (`user_roles` → `role_permissions` JOIN)

For a typical request checking 3 permissions = **6 queries**.

**Mitigation**: Cache the permission set per-request using a static property or service singleton. Example:
```php
private static array $cache = [];

public function hasPermission($code): bool {
    $key = $this->id . ':' . $code;
    return self::$cache[$key] ??= $this->resolvePermission($code);
}
```

### asset.view.team scoping in index()
```php
User::where('manager_id', $user->id)->pluck('id')
```
Runs a separate query for every supervisor listing request. For large teams, this could be expensive. **Mitigation**: use subquery instead of pluck/whereIn.

---

## 6. Security Audit

### Scope Bypass Possibilities
| Scenario | Status |
|---|---|
| Employee calling `changeStatus` with `asset.view.own` | Blocked by route middleware (`asset.change_status` required) |
| Supervisor trying to assign to external user | Blocked by `enforceAssigneeScopeGuard()` |
| Admin with explicit `scope='own'` via direct permission | Correctly restricted (direct row overrides role) |
| Unauthenticated access | Blocked by `auth:sanctum` middleware |

### Missing Authorization Checks
| Endpoint | Gap | Risk |
|---|---|---|
| `DELETE /api/assets/{id}` | No endpoint — risk is moot | N/A |
| `PUT /api/assets/{id}` | No scope enforcement — any user with `asset.update` can edit any asset | MEDIUM |
| `POST /api/assets` | No scope enforcement — any user with `asset.create` can create | LOW (creation is global) |

### Admin Wildcard Permission
Admin gets all permissions via `['*']` wildcard. Any new permission seeded automatically becomes admin-accessible. This is intentional but means new sensitive permissions must be carefully considered before seeding.

---

## 7. Flutter Integration Gaps

### Response Structure Gaps for Flutter

| Gap | Affected Resource | Recommendation |
|---|---|---|
| `UserResource` exposes raw FK IDs | User responses | Restructure to return nested `department`, `manager` objects |
| `assigned_to` UUID not resolved in status responses | `PUT /status` response | Include `assigned_to_user: {id, name, email}` in response |
| No `current_assignment` field on Asset | `GET /assets/{id}` | Add `current_assignment` to `AssetResource` showing active assignment |
| Asset list doesn't show who it's assigned to | `GET /assets` | Add `assigned_to` field in list response |
| `note` field on Asset (singular) vs `notes` in assignments | Mixed naming | Standardize: use `notes` everywhere |

### Missing Filter/Search Endpoints
| Feature | Status |
|---|---|
| `GET /api/assets?status=assigned` | ❌ Missing — Flutter needs to filter by status |
| `GET /api/assets?search=laptop` | ❌ Missing — search by name/serial/UIA |
| `GET /api/assets?category_id=...` | ❌ Missing |
| `GET /api/users?search=john` | ❌ Missing |

### Authentication Flow
| Feature | Status |
|---|---|
| `POST /api/login` | ✅ |
| Token storage (Sanctum) | ✅ |
| `POST /api/logout` (revoke token) | ❌ Missing |
| `GET /api/auth/me` (profile) | Partially — `/api/user` returns raw model |
| Password change | ❌ Missing |

---

## 8. Migration Compatibility (Inventory-App → New API)

### Old App Architecture
The `Inventory-App` (Flutter) uses:
- **Firebase** (Firestore + Firebase Auth) — cloud NoSQL
- **Riverpod** state management
- **Local storage** (`SharedPreferences` for caching)
- **CSV/Excel import** for bulk data import
- **Firestore-based datasources** (building datasource, department datasource, etc.)

### Key Breaking Changes

| Old (Firebase) | New (Laravel API) | Impact |
|---|---|---|
| Firestore document IDs (Firestore auto-ID) | UUID v4 (`HasUuids`) | Format compatible — both are strings |
| Firebase Auth tokens | Laravel Sanctum tokens | Complete auth swap required |
| Real-time listeners (`StreamBuilder`) | REST polling or WebSockets | Flutter must switch from streams to polling/refresh |
| `asset.status` was free-text | Now ENUM: `available/assigned/maintenance/lost/writtenOff` | Flutter must validate against enum values |
| No `assigned_to` / assignment model | Full assignment lifecycle with `AssetAssignment` model | Flutter screens need redesign for assignment flow |
| Asset model had `sections` concept | New API uses `location` (location_id FK) | Field mapping required |
| Import via CSV/XLS to Firestore | Import endpoints NOT yet in API | CSV import feature is blocked until backend endpoints are added |
| No RBAC (Firebase roles were simple) | Full hybrid RBAC with scopes | Flutter UI must conditionally show/hide features based on role |

### Required Adapters
1. **Auth adapter**: Replace Firebase Auth with Sanctum token management
2. **API client**: Replace Firestore SDK with `http`/`dio` package for REST
3. **Asset model**: Add `status`, `assignments`, `history_logs` fields
4. **Assignment screen**: Implement the assignment workflow UI (new feature)
5. **Permission-aware UI**: Show/hide actions based on `effective_permissions` from `GET /users/{id}/permissions`
