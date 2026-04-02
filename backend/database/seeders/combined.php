AdminUserSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use App\Models\User;
use App\Models\Department;
use App\Models\Role;

class AdminUserSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            // Retrieve strictly identified department
            $dept = Department::where('name', 'Central Information Technology')->first();
            if (!$dept) {
                throw new \Exception("Cannot seed Admin User: Missing Department.");
            }
            
            $admin = User::firstOrCreate(
                ['email' => 'admin@university.edu'],
                [
                    'first_name' => 'System',
                    'last_name' => 'Administrator',
                    'employee_number' => 'SYS-001',
                    'password' => Hash::make('ChangeMe123!'),
                    'must_change_password' => true,
                    'department_id' => $dept->id,
                    'is_active' => true,
                ]
            );
            
            $adminRole = Role::where('name', 'admin')->first();
            if ($adminRole) {
                DB::table('user_roles')->updateOrInsert([
                    'user_id' => $admin->id,
                    'role_id' => $adminRole->id
                ]);
            }
        });
    }
}


CategorySeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use App\Models\Category;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            $categories = ['Electronics', 'Furniture', 'Networking', 'Vehicles'];
            
            foreach ($categories as $category) {
                Category::firstOrCreate(['name' => $category]);
            }
        });
    }
}


DatabaseSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $this->call([
            OrganizationSeeder::class,
            RoleSeeder::class,
            PermissionSeeder::class,
            RolePermissionSeeder::class,
            CategorySeeder::class,
            UnitOfMeasureSeeder::class,
            AdminUserSeeder::class,
            TestUserSeeder::class,
        ]);
    }
}


OrganizationSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Location;

class OrganizationSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            $dept = Department::firstOrCreate(['name' => 'Central Information Technology']);
            
            $bldg = Building::firstOrCreate(
                ['name' => 'Main Tech Hub', 'department_id' => $dept->id]
            );
            
            $level = Level::firstOrCreate(
                ['name' => 'Floor 1', 'building_id' => $bldg->id]
            );
            
            Location::firstOrCreate(
                ['name' => 'Server Room Alpha', 'level_id' => $level->id]
            );
        });
    }
}


PermissionSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use App\Models\Permission;

class PermissionSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            $permissions = [
                'asset.create',
                'asset.assign',
                'asset.return',
                'asset.view',
                'asset.view.own',
                'asset.delete',
                'user.create',
                'user.manage',
                'user.view.team',
                'role.assign',
                'report.view',
                'report.view.team',
                'history.view'
            ];
            
            foreach ($permissions as $code) {
                Permission::firstOrCreate(
                    ['code' => $code],
                    ['description' => "Allows standard system action: {$code}"]
                );
            }
        });
    }
}


RolePermissionSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use App\Models\Role;
use App\Models\Permission;

class RolePermissionSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            $mappings = [
                'admin' => ['*'],
                'supervisor' => [
                    'asset.assign', 'asset.return', 'asset.view',
                    'user.view.team', 'report.view.team'
                ],
                'employee' => ['asset.view.own'],
                'auditor' => ['asset.view', 'history.view', 'report.view']
            ];
            
            $allPermissions = Permission::all();
            
            foreach ($mappings as $roleName => $perms) {
                $role = Role::where('name', $roleName)->first();
                if (!$role) continue;
                
                $permIds = [];
                if ($perms === ['*']) {
                    $permIds = $allPermissions->pluck('id')->toArray();
                } else {
                    $permIds = Permission::whereIn('code', $perms)->pluck('id')->toArray();
                }
                
                foreach ($permIds as $pid) {
                    DB::table('role_permissions')->updateOrInsert([
                        'role_id' => $role->id,
                        'permission_id' => $pid
                    ]);
                }
            }
        });
    }
}


RoleSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use App\Models\Role;

class RoleSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            $roles = ['admin', 'supervisor', 'employee', 'auditor'];
            
            foreach ($roles as $role) {
                Role::firstOrCreate(['name' => $role]);
            }
        });
    }
}


TestUserSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use App\Models\User;
use App\Models\Department;
use App\Models\Role;

class TestUserSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            // Retrieve root department created in OrganizationSeeder
            $dept = Department::where('name', 'Central Information Technology')->first();
            if (!$dept) {
                throw new \Exception("Cannot seed Test Users: Missing Department.");
            }
            
            // Standard password for test users
            $password = Hash::make('Password123!');
            
            // Create Supervisor
            $supervisor = User::firstOrCreate(
                ['email' => 'supervisor@university.edu'],
                [
                    'first_name' => 'Test',
                    'last_name' => 'Supervisor',
                    'employee_number' => 'TST-SUP',
                    'password' => $password,
                    'must_change_password' => false,
                    'department_id' => $dept->id,
                    'is_active' => true,
                ]
            );
            
            $supervisorRole = Role::where('name', 'supervisor')->first();
            if ($supervisorRole) {
                DB::table('user_roles')->updateOrInsert([
                    'user_id' => $supervisor->id,
                    'role_id' => $supervisorRole->id
                ]);
            }
            
            // Create Employee under Supervisor
            $employee = User::firstOrCreate(
                ['email' => 'employee@university.edu'],
                [
                    'first_name' => 'Test',
                    'last_name' => 'Employee',
                    'employee_number' => 'TST-EMP',
                    'password' => $password,
                    'must_change_password' => false,
                    'department_id' => $dept->id,
                    'manager_id' => $supervisor->id,
                    'is_active' => true,
                ]
            );
            
            $employeeRole = Role::where('name', 'employee')->first();
            if ($employeeRole) {
                DB::table('user_roles')->updateOrInsert([
                    'user_id' => $employee->id,
                    'role_id' => $employeeRole->id
                ]);
            }
            
            // Create Auditor
            $auditor = User::firstOrCreate(
                ['email' => 'auditor@university.edu'],
                [
                    'first_name' => 'Test',
                    'last_name' => 'Auditor',
                    'employee_number' => 'TST-AUD',
                    'password' => $password,
                    'must_change_password' => false,
                    'department_id' => $dept->id,
                    'is_active' => true,
                ]
            );
            
            $auditorRole = Role::where('name', 'auditor')->first();
            if ($auditorRole) {
                DB::table('user_roles')->updateOrInsert([
                    'user_id' => $auditor->id,
                    'role_id' => $auditorRole->id
                ]);
            }
        });
    }
}


UnitOfMeasureSeeder.php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use App\Models\UnitOfMeasure;

class UnitOfMeasureSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {
            $units = [
                ['name' => 'Piece', 'abbreviation' => 'pc'],
                ['name' => 'Kilogram', 'abbreviation' => 'kg'],
                ['name' => 'Liter', 'abbreviation' => 'l']
            ];
            
            foreach ($units as $unit) {
                UnitOfMeasure::firstOrCreate(
                    ['name' => $unit['name']],
                    ['abbreviation' => $unit['abbreviation']]
                );
            }
        });
    }
}


