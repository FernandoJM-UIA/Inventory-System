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
