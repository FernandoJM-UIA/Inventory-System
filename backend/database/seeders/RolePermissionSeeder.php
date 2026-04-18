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
                    'asset.change_status', 'asset.view.team', 'asset.history.view',
                    'category.view', 'unit.view', 'location.view', 'level.view',
                    'building.view', 'department.view', 'user.view.team',
                    'user.update.team', 'user.permission.override.team', 'report.view.team',
                    'user.view.permissions', 'user.view.own'
                ],
                'employee' => [
                    'asset.view.own', 'asset.history.view.own', 'report.view.own', 'user.view.own'
                ],
                'auditor' => [
                    'asset.view.own', 'asset.history.view', 'user.view', 'department.view', 
                    'building.view', 'level.view', 'location.view', 'category.view', 
                    'unit.view', 'report.view', 'user.view.own'
                ]
            ];
            
            $allPermissions = Permission::all();
            
            foreach ($mappings as $roleName => $perms) {
                $role = Role::where('name', $roleName)->first();
                if (!$role) continue;
                
                // Clear existing permissions to recreate perfectly matching matrix
                DB::table('role_permissions')->where('role_id', $role->id)->delete();
                
                $permIds = [];
                if ($perms === ['*']) {
                    $permIds = $allPermissions->pluck('id')->toArray();
                } else {
                    $permIds = Permission::whereIn('code', $perms)->pluck('id')->toArray();
                }
                
                foreach ($permIds as $pid) {
                    DB::table('role_permissions')->insert([
                        'role_id' => $role->id,
                        'permission_id' => $pid
                    ]);
                }
            }
        });
    }
}
