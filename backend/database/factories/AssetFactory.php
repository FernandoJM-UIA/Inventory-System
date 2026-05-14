<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;
use App\Models\Category;
use App\Models\Location;
use App\Models\UnitOfMeasure;

/**
 * @extends \Illuminate\Database\Eloquent\Factories\Factory<\App\Models\Asset>
 */
class AssetFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'name' => fake()->words(3, true),
            'serial_number' => fake()->unique()->bothify('SN-####-????'),
            'uia_number' => fake()->unique()->bothify('UIA-####'),
            'status' => 'available',
            'category_id' => Category::factory(),
            'location_id' => Location::factory(),
            'unit_of_measure_id' => UnitOfMeasure::factory(),
            'notes' => fake()->sentence(),
        ];
    }
}
