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
                ['name' => 'Main Tech Hub'],
                ['department_id' => $dept->id]
            );
            
            $level = Level::firstOrCreate(
                ['name' => 'Floor 1'],
                ['building_id' => $bldg->id]
            );
            
            Location::firstOrCreate(
                ['name' => 'Server Room Alpha', 'level_id' => $level->id]
            );
        });
    }
}
