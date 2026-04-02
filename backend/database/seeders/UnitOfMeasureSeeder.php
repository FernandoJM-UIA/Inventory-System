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
