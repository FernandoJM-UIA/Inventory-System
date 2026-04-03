# RBAC Security Adjustments

## Objective
The initial implementation strictly constrained the Employee and Auditor roles to the `asset.view.own` permission but failed to update the API endpoints (`/assets` and `/assets/{asset}`) and Controller to properly accept and scope this capability. Additionally, the route was locked behind `permission:asset.view`. 

Both roles must safely access the API endpoints but strictly receive context-scoped results (their own active assigned assets). Global tracking via `asset.view` remains strictly intact for administrative personnel.

## Changes Applied
1. **API Endpoints (`routes/api.php`)**
   Changed the generic middleware `permission:asset.view` to accept either condition: `permission:asset.view|asset.view.own` for both `index` and `show` actions.

2. **Scoping Logic (`AssetController@index` & `@show`)**
   Updated the controller to dynamically identify if the user strictly commands scoped permissions. 
   - `index`: Injects a `whereHas('assignments')` constraint filtering returned models exclusively to those assigned to the User's ID where `returned_at` is null.
   - `show`: Queries the single asset for a valid assignment belonging to the user before exposing it, throwing a 403 Forbidden payload if ownership validation fails.

3. **Seeder Overrides (`RolePermissionSeeder`)**
   Ensured the `auditor` role explicitly uses `asset.view.own` per the strict rule changes (overriding previous `asset.view`).

## Before vs After
**Before:** Employees could not view their own assets. Attempting to hit `/assets` returned a 403 error due to strict middleware definitions omitting their scope, rendering their dashboard broken. 
**After:** `/assets` gracefully assesses permission tier upon request resolution. Employees retrieve exclusively their assigned hardware, protecting standard access control boundaries, while admins maintain absolute visibility unhindered.

## Risks
**Low.** The fallback check mandates the user to have global `asset.view` to bypass scoping. 

## Verification
Login as a seeded Employee.
`GET /api/assets` -> Returns only assigned payloads.
Login as Admin.
`GET /api/assets` -> Returns full inventory catalog.
