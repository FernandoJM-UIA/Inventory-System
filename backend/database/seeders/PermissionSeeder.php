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
                'asset.create' => 'Create new assets',
                'asset.update' => 'Update any asset information',
                'asset.delete' => 'Delete assets',
                // asset.assign and asset.return are REMOVED — replaced by asset.change_status
                'asset.view' => 'View all assets',
                'asset.history.view' => 'View asset history logs',
                'asset.change_status' => 'Change asset lifecycle status (available/assigned/maintenance/lost/writtenOff)',
                'category.create' => 'Create categories',
                'category.update' => 'Update categories',
                'category.delete' => 'Delete categories',
                'category.view' => 'View asset categories',
                'unit.create' => 'Create units of measure',
                'unit.update' => 'Update units',
                'unit.delete' => 'Delete units',
                'unit.view' => 'View units of measure',
                'location.create' => 'Create locations',
                'location.update' => 'Update locations',
                'location.delete' => 'Delete locations',
                'location.view' => 'View locations',
                'level.create' => 'Create building levels',
                'level.update' => 'Update levels',
                'level.delete' => 'Delete levels',
                'level.view' => 'View building levels',
                'building.create' => 'Create buildings',
                'building.update' => 'Update buildings',
                'building.delete' => 'Delete buildings',
                'building.view' => 'View buildings',
                'department.create' => 'Create departments',
                'department.update' => 'Update departments',
                'department.delete' => 'Delete departments',
                'department.view' => 'View departments',
                'user.create' => 'Create users',
                'user.update' => 'Update user info',
                'user.view' => 'View all users',
                'user.delete' => 'Delete users',
                'user.assign.manager' => 'Assign managers',
                'role.create' => 'Create roles',
                'role.update' => 'Update roles',
                'role.delete' => 'Delete roles',
                'role.assign' => 'Assign roles to users',
                'permission.create' => 'Create permissions',
                'permission.update' => 'Update permissions',
                'permission.delete' => 'Delete permissions',
                'user.permission.override' => 'Assign user-level permissions',
                'report.view' => 'View all reports',
                'report.export' => 'Export reports',
                // Supervisor specific
                'asset.view.team' => 'View assets assigned to team members',
                'user.view.team' => 'View their team users',
                'user.update.team' => 'Update info for team users',
                'user.permission.override.team' => 'Temporarily grant permissions to team members',
                'report.view.team' => 'Access reports filtered by their team',
                // Employee specific
                'asset.view.own' => 'View assets assigned to them',
                'asset.history.view.own' => 'View their own asset history',
                'report.view.own' => 'Access personal usage reports',
                'asset.request.return' => 'Request return of asset',
                // Direct permission management
                'user.permission.grant' => 'Grant direct permissions to a user',
                'user.permission.revoke' => 'Revoke direct permissions from a user',
                'user.view.permissions' => 'View effective permissions for a user',
                'user.view.own' => 'View their own user profile and assignments',
                // Assignment Import
                'import.assignments.create' => 'Initiate and edit assignment imports',
                'import.assignments.view' => 'View draft assignment import sessions',
                'import.assignments.commit' => 'Commit assignment imports to the database',
            ];
            
            foreach ($permissions as $code => $description) {
                Permission::updateOrCreate(
                    ['code' => $code],
                    ['description' => $description]
                );
            }
        });
    }
}
