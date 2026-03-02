# Task: Configure Global Gate Logic in AuthServiceProvider

## Objective
Configure Laravel's authorization Gate in `AuthServiceProvider` to implement a strict three-tier access control hierarchy: Superadmin overrides → Role-based permissions → Default deny.

## Context
The Gate is the central authorization control point. All API policy checks (`$this->authorize()`, `can()`, `Gate::check()`) go through it. The hierarchy must be: if the user is a superadmin, allow everything. Otherwise, check role-based permissions. Otherwise, deny.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A (new authorization logic)
- Gate must support Redis cache lookups for permissions (Phase 08 Task 01 will add caching; this task must structure code to allow it)
- No policy files should be created — use Gate abilities exclusively

## Inputs
- `User` model with `roles` and permissions relations (Phase 03 Task 01)
- `roles`, `permissions`, `role_has_permissions`, `user_has_roles` tables (Phase 02 Task 04)

## Expected Output
- `app/Providers/AuthServiceProvider.php` has a `Gate::before()` closure for superadmin bypass
- `Gate::define()` calls register each permission name from `app/Enums/Permission.php`
- Permission checks query `user_has_roles → role_has_permissions → permissions` chain
- Unauthorized users receive HTTP 403

## Required Schema (if database task)
N/A

## Implementation Steps
1. Create `app/Enums/Permission.php`:
   ```php
   <?php
   namespace App\Enums;

   enum Permission: string {
       case AssetsView   = 'assets.view';
       case AssetsCreate = 'assets.create';
       case AssetsUpdate = 'assets.update';
       case AssetsDelete = 'assets.delete';
       case AssetsAssign = 'assets.assign';
       case UsersView    = 'users.view';
       case UsersCreate  = 'users.create';
       case UsersUpdate  = 'users.update';
       case UsersDelete  = 'users.delete';
       case RolesManage  = 'roles.manage';
       case ReportsView  = 'reports.view';
   }
   ```
2. In `AuthServiceProvider::boot()`:
   ```php
   // Tier 1: Superadmin bypass
   Gate::before(function (User $user, string $ability): ?bool {
       if ($user->roles()->where('name', 'superadmin')->exists()) {
           return true;
       }
       return null; // Fall through to Tier 2
   });

   // Tier 2: Register all permissions
   foreach (Permission::cases() as $permission) {
       Gate::define($permission->value, function (User $user) use ($permission): bool {
           return $user->roles()
               ->whereHas('permissions', fn($q) => $q->where('name', $permission->value))
               ->exists();
       });
   }
   // Tier 3: Default deny — Gate returns false for undefined abilities
   ```

## Acceptance Criteria
- `Gate::before()` returns `true` (not null, not false) for any user with role `superadmin`.
- A user without the `assets.create` permission receives `false` from `Gate::check('assets.create', $user)`.
- A user with the `assets.create` permission receives `true`.
- All `Permission::cases()` enum values are registered as Gate abilities.
- HTTP 403 is returned on any unauthorized policy check in the API.

## Validation Commands
```bash
# Verify AuthServiceProvider has Gate::before
grep "Gate::before" backend/app/Providers/AuthServiceProvider.php

# Verify Permission enum exists
ls backend/app/Enums/Permission.php

# Verify all permissions registered (count should match Permission enum cases)
grep "Gate::define" backend/app/Providers/AuthServiceProvider.php | wc -l

# Functional test via tinker
docker compose exec app php artisan tinker --execute="
\$superadmin = App\Models\User::whereHas('roles', fn(\$q) => \$q->where('name','superadmin'))->first();
if (\$superadmin) {
    echo Gate::forUser(\$superadmin)->check('assets.delete') ? 'OK: superadmin bypasses' : 'ERROR: superadmin denied';
}
"
```
