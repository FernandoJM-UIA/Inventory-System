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
            // Seed structural entities as standalone records (Decoupled Schema)
            
            Department::firstOrCreate(['name' => 'Central Information Technology']);
            Department::firstOrCreate(['name' => 'Human Resources']);
            Department::firstOrCreate(['name' => 'Finance and Accounting']);
            
            Building::firstOrCreate(['name' => 'Main Tech Hub']);
            Building::firstOrCreate(['name' => 'Administrative Center']);
            Building::firstOrCreate(['name' => 'South Campus Annex']);
            
            Level::firstOrCreate(['name' => 'Floor 1', 'level_number' => 1]);
            Level::firstOrCreate(['name' => 'Floor 2', 'level_number' => 2]);
            Level::firstOrCreate(['name' => 'Basement', 'level_number' => 0]);
            
            Location::firstOrCreate(['name' => 'Server Room Alpha']);
            Location::firstOrCreate(['name' => 'Help Desk Station 1']);
            Location::firstOrCreate(['name' => 'Storage Room B']);
        });
    }
}
