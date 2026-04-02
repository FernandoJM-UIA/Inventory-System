# 🚀 Seeder Execution Log: Inventory & Asset Management System

This persistent log documents the execution strategy for scaffolding foundational system data within the Dockerized Postgres/Laravel environment.

## 1. Seeder Creation Commands
Run these commands strictly to generate the scaffolding stubs inside your container, then replace the files with the provided implementation code:
```bash
docker exec -it app php artisan make:seeder OrganizationSeeder
docker exec -it app php artisan make:seeder RoleSeeder
docker exec -it app php artisan make:seeder PermissionSeeder
docker exec -it app php artisan make:seeder RolePermissionSeeder
docker exec -it app php artisan make:seeder AdminUserSeeder
```
- **Why these exist:** The system cannot function without structural anchors (Locations) and access logic (RBAC constraints, Default Admin logic).

## 2. Seeder Design Decisions & Dependencies
- **OrganizationSeeder**: Generates a generic 'Central Information Technology' department mapping down to a 'Server Room Alpha'. **Required before AdminUserSeeder** because users must biologically belong to a `department_id` to validate against the strict foreign key constraints defined in the migrations.
- **RoleSeeder & PermissionSeeder**: Seed the core identity rules mathematically preventing `null` relations.
- **RolePermissionSeeder**: Maps the matrix matrix using safe pivot inserts. Requires the Roles and Permissions seeders to exist first.
- **AdminUserSeeder**: Initializes an account `admin@university.edu` using the strict `Hash::make('ChangeMe123!')` directive. Demands `must_change_password = true` native support. Requires OrganizationSeeder and RoleSeeder dependencies.

## 3. RBAC Explanation
- **Why Roles Exist:** High-order grouping mechanisms. Admin, Supervisor, Employee, and Auditor provide clear organizational slices of capability.
- **Why Permissions are structured like `[domain].[action]`:** Deeply granular scopes that map directly to Laravel Gates. Allowing an auditor to simply view data without destructive write capability limits enterprise liability.
- **How Mapping Works:** The system dynamically bridges roles to permissions in the pivot table based on a predefined array matrix, guaranteeing an employee only gets `asset.view.own` preventing dashboard leaks.

## 4. Seeder Execution
Once all files are populated:
```bash
docker exec -it app php artisan db:seed
```
- **What happens internally:** The `DatabaseSeeder` root class kicks off a chain of executions strictly sequenced: Organizations -> Roles -> Permissions -> Pivots -> Users.
- **Order Importance:** If `AdminUserSeeder` fires before `OrganizationSeeder`, PostgreSQL will actively block the transaction via the `restrictOnDelete()` constraint missing a valid UUID for the `department_id`.

## 5. Safety Measures Applied
- **`firstOrCreate()`**: Used universally on core tables. Prevents accidental mass duplication if a developer blindly types `php artisan db:seed` multiple times on a living server.
- **`DB::transaction()`**: Wraps every major insert cascade. If an exception triggers mid-seed (e.g., hash generation fails), the query automatically rolls back the entire block, preventing partial DB pollution and orphaned records.

## 6. Troubleshooting
- **Foreign Key Failures (`SQLSTATE[23503]`)**: Indicates you ran a single seeder out-of-order manually (`php artisan db:seed --class=AdminUserSeeder`). Rely strictly on the master `DatabaseSeeder` sequential execution.
- **Missing Roles/Permissions in Pivot**: Make sure you haven't misspelled an array matrix key against a seeded Role alias.
- **Class Model errors**: Ensure Eloquent Models are properly scaffolded and include the correct `protected $fillable` arrays to allow `firstOrCreate` to assign massive datasets across UUID boundaries.
