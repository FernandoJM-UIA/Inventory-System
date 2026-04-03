<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Asset;
use App\Models\Category;
use App\Models\Location;
use App\Models\UnitOfMeasure;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Role;
use App\Models\Permission;

class AssignmentWorkflowTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $employee;
    protected $asset;

    protected function setUp(): void
    {
        parent::setUp();
        
        $dept = Department::firstOrCreate(['name' => 'IT']);
        $bldg = Building::firstOrCreate(['name' => 'HQ'], ['department_id' => $dept->id]);
        $lvl = Level::firstOrCreate(['name' => 'Floor 1'], ['building_id' => $bldg->id]);
        
        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User',
            'email' => 'admin@test.com', 'password' => 'password',
            'department_id' => $dept->id
        ]);

        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@test.com', 'password' => 'password',
            'department_id' => $dept->id
        ]);

        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $pAssign = Permission::firstOrCreate(['code' => 'asset.assign']);
        $pReturn = Permission::firstOrCreate(['code' => 'asset.return']);
        $adminRole->permissions()->syncWithoutDetaching([$pAssign->id, $pReturn->id]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        $category = Category::firstOrCreate(['name' => 'Tech']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'Piece'], ['abbreviation' => 'pc']);
        $location = Location::firstOrCreate(['name' => 'Room A'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name' => 'Tablet',
            'uia_number' => 'TAB-123',
            'category_id' => $category->id,
            'unit_of_measure_id' => $unit->id,
            'location_id' => $location->id,
            'status' => 'available'
        ]);
    }

    public function test_assign_asset()
    {
        $deadline = now()->addDays(14)->toIso8601String();
        
        $this->actingAs($this->admin)
            ->postJson("/api/assets/{$this->asset->id}/assign", [
                'user_id' => $this->employee->id,
                'note' => 'For field work',
                'return_deadline' => $deadline
            ])
            ->assertStatus(200);

        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $this->asset->id,
            'user_id' => $this->employee->id,
            'notes' => 'For field work'
        ]);
    }

    public function test_return_asset()
    {
        // First assign
        $this->actingAs($this->admin)->postJson("/api/assets/{$this->asset->id}/assign", [
            'user_id' => $this->employee->id
        ]);
        
        $this->assertEquals('assigned', $this->asset->fresh()->status);

        // Then return
        $this->actingAs($this->admin)
            ->postJson("/api/assets/{$this->asset->id}/return", [
                'notes' => 'Screen scratched'
            ])
            ->assertStatus(200);

        $this->assertEquals('available', $this->asset->fresh()->status);
        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id' => $this->asset->id,
            'returned_at' => null
        ]);
    }

    public function test_invalid_assignment()
    {
        $this->actingAs($this->admin)->postJson("/api/assets/{$this->asset->id}/assign", [
            'user_id' => $this->employee->id
        ]);

        // Attempt double assignment
        $this->actingAs($this->admin)
            ->postJson("/api/assets/{$this->asset->id}/assign", [
                'user_id' => $this->employee->id
            ])
            ->assertStatus(422); // Logic exception mapped to 422
    }
}
