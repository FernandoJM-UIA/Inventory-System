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
