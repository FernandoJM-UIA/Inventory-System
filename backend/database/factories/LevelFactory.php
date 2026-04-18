<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;
use App\Models\Building;

/**
 * @extends \Illuminate\Database\Eloquent\Factories\Factory<\App\Models\Level>
 */
class LevelFactory extends Factory
{
    public function definition(): array
    {
        return [
            'name' => 'Floor ' . fake()->unique()->numberBetween(1, 10),
            'level_number' => fake()->numberBetween(1, 10),
            'building_id' => Building::factory(),
        ];
    }
}
