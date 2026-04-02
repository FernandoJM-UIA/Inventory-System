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
