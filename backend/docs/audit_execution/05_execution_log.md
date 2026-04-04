# 05 Execution Log

## Command 1
```
docker exec inventory_app php artisan db:seed --class=PermissionSeeder
```
**Purpose:** Insert `asset.view.team` permission into the permissions table so the new Supervisor scope works end-to-end.
**Result:** Succeeded. Permission row inserted via `updateOrCreate` (idempotent).

---

## Command 2
```
docker exec inventory_app php artisan db:seed --class=RolePermissionSeeder
```
**Purpose:** Replace Supervisor's old `asset.view` mapping with `asset.view.team`, enforcing STRICT Option A.
**Result:** Succeeded. Pivot table cleared and re-populated for all four roles atomically inside a DB transaction.

---

## Command 3
```
docker exec inventory_app php artisan test
```
**Purpose:** Validate the full test suite after all RBAC, controller, resource, and route changes.

**Result (round 1):** `47 passed, 2 failed`
- Failures: `assign returns asset with user embedded` and `full lifecycle … assign …`
- Root cause: `AssetResource` did not include `assignments` in its serialized output.

---

## Fix Applied
- **`AssetResource.php`**: Added `whenLoaded('assignments', ...)` and `whenLoaded('historyLogs', ...)` blocks. Both are conditional — zero performance impact on list endpoints.

---

## Command 4 (re-run)
```
docker exec inventory_app php artisan test
```
**Purpose:** Confirm all failures resolved.
**Result:** ✅ `49 passed, 0 failed` (158 assertions, 1.39s)

---

## Files Changed This Session

| File | Change |
|------|--------|
| `PermissionSeeder.php` | Added `asset.view.team` permission |
| `RolePermissionSeeder.php` | Supervisor now uses `asset.view.team` instead of `asset.view` |
| `AssetController.php` | Full rewrite: team scoping, `history()` endpoint, `store` refresh, `return` with data |
| `UserController.php` | Full rewrite: granular update scope, `destroy` method, self-deletion guard |
| `AssetResource.php` | Added `assignments` (with nested user) and `history_logs` conditional keys |
| `routes/api.php` | Added `GET /assets/{asset}/history`, updated middleware strings to granular permissions |
| `tests/Feature/UserRBACScopeTest.php` | New — 11 tests covering admin/supervisor/employee/auditor user CRUD |
| `tests/Feature/AssetHistoryTest.php` | New — 7 tests covering status, assignment embedding, return data, history, full lifecycle |
