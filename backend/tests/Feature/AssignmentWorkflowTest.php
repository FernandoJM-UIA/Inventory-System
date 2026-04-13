<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Asset;
use App\Models\AssetAssignment;
use App\Models\Category;
use App\Models\Location;
use App\Models\UnitOfMeasure;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Role;
use App\Models\Permission;

/**
 * Tests asset state transitions through the unified PUT /api/assets/{id}/status endpoint.
 * Replaces old assign/return workflow tests.
 */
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
        $lvl  = Level::firstOrCreate(['name' => 'Floor 1'], ['building_id' => $bldg->id]);

        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User',
            'email' => 'admin@test.com', 'password' => 'password',
            'department_id' => $dept->id,
        ]);

        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@test.com', 'password' => 'password',
            'department_id' => $dept->id,
        ]);

        // Admin has asset.change_status (scope: all)
        $adminRole   = Role::firstOrCreate(['name' => 'admin']);
        $pChange     = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pView       = Permission::firstOrCreate(['code' => 'asset.view']);
        $adminRole->permissions()->syncWithoutDetaching([$pChange->id, $pView->id]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        $category = Category::firstOrCreate(['name' => 'Tech']);
        $unit     = UnitOfMeasure::firstOrCreate(['name' => 'Piece'], ['abbreviation' => 'pc']);
        $location = Location::firstOrCreate(['name' => 'Room A'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name'               => 'Tablet',
            'uia_number'         => 'TAB-123',
            'category_id'        => $category->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $location->id,
        ]);
    }

    /** Transition available → assigned */
    public function test_assign_asset(): void
    {
        $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->employee->id,
                'notes'       => 'For field work',
            ])
            ->assertStatus(200)
            ->assertJsonPath('data.status', 'assigned');

        $this->assertDatabaseHas('assets', [
            'id'     => $this->asset->id,
            'status' => 'assigned',
        ]);
    }

    /** Transition assigned → available (return) */
    public function test_return_asset(): void
    {
        // Put into assigned state first
        $this->asset->status = 'assigned';
        $this->asset->save();

        AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->employee->id,
            'assigned_by' => $this->admin->id,
        ]);

        $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status' => 'available',
                'notes'  => 'Screen scratched',
            ])
            ->assertStatus(200)
            ->assertJsonPath('data.status', 'available');

        $this->assertEquals('available', $this->asset->fresh()->status);
        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'returned_at' => null,
        ]);
    }

    /** Same-status transition rejected (422) */
    public function test_same_status_rejected(): void
    {
        // Asset is already 'available'
        $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'available'])
            ->assertStatus(422);
    }

    /** User without permission cannot change status (403) */
    public function test_user_without_permission_cannot_change_status(): void
    {
        $this->actingAs($this->employee)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
            ->assertStatus(403);
    }
}
