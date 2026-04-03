# RBAC Implementation History Log

## Objective
To map the complete multi-tier Role-Based Access Control matrix into the actual PostgreSQL physical database. This involves tracking strict user permissions and user-level overrides (`allow`/`deny`).

## File Modifications

### Models Configuration
1. **`app/Models/Role.php` and `app/Models/Permission.php`**
   - Added `belongsToMany` relationships linking `roles` to `permissions` via the `role_permissions` pivot table.

2. **`app/Models/User.php`**
   - Added `directPermissions()` to capture the `user_permissions` table overrides (`valid_from`, `valid_until`, `effect`).
   - Overhauled `hasPermission($code)` method algorithm to:
     1. Prioritize strict checks of user-specific temporal overrides. If an active override is found, either perfectly grant or deny it.
     2. Fallback naturally to standard role mappings utilizing the `roles()->whereHas('permissions')` chain securely.

### Seeder Population
1. **`database/seeders/PermissionSeeder.php`**
   - Inserted array mapping representing ~40 standard system actions (`asset.create` to `report.export`) including special hierarchical capabilities (`user.permission.override.team`).
2. **`database/seeders/RolePermissionSeeder.php`**
   - **Admin**: Script programmed to loop and map `Role::where('name', 'admin')` to absolutely `['*']` valid codes.
   - **Supervisor**: Restricted selectively to `asset.assign`, `asset.return`, `category.view`, and other explicit `*.team` permissions.
   - **Employee**: Mapped to internal `.own` validations.
   - **Auditor**: Passed strictly read-only matrix vectors.

## Execution History

The matrices were directly synced into the active database using the following commands:
```bash
docker exec inventory_app bash -c "php artisan db:seed --class=PermissionSeeder && php artisan db:seed --class=RolePermissionSeeder"
```

## Validation & Verification
1. Verifying via Tinker ensures that calling `$adminUser->hasPermission('report.export')` yields `true`.
2. Verifying a supervisor checks `$supervisor->hasPermission('asset.delete')` cleanly bounces back and returns `false`.
3. If an explicit `$supervisor` tries to assign an asset to a user, it successfully resolves `true`, assuming no active `user_permissions` overrides natively restrict it.
