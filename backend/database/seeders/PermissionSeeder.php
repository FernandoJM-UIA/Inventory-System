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
