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
