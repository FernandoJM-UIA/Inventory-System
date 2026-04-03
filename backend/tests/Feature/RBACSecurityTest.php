<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Location;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Asset;
use App\Models\Role;
use App\Models\Permission;

class RBACSecurityTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $employee;
    protected $auditor;
    protected $assetA;
    protected $assetB;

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

        $this->auditor = User::create([
            'first_name' => 'Auditor', 'last_name' => 'User',
            'email' => 'aud@test.com', 'password' => 'password',
            'department_id' => $dept->id
        ]);

        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $empRole = Role::firstOrCreate(['name' => 'employee']);
        $audRole = Role::firstOrCreate(['name' => 'auditor']);

        $pView = Permission::firstOrCreate(['code' => 'asset.view']);
        $pViewOwn = Permission::firstOrCreate(['code' => 'asset.view.own']);

        $adminRole->permissions()->syncWithoutDetaching([$pView->id]);
        $empRole->permissions()->syncWithoutDetaching([$pViewOwn->id]);
        $audRole->permissions()->syncWithoutDetaching([$pViewOwn->id]); // Auditor restricted per rule

        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
        $this->employee->roles()->syncWithoutDetaching([$empRole->id]);
        $this->auditor->roles()->syncWithoutDetaching([$audRole->id]);

        $category = Category::firstOrCreate(['name' => 'Tech']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'Piece'], ['abbreviation' => 'pc']);
        $location = Location::firstOrCreate(['name' => 'Room A'], ['level_id' => $lvl->id]);

        $this->assetA = Asset::create([
            'name' => 'Tablet', 'uia_number' => 'TAB-1', 'status' => 'assigned',
            'category_id' => $category->id, 'unit_of_measure_id' => $unit->id, 'location_id' => $location->id
        ]);
        
        $this->assetB = Asset::create([
            'name' => 'Laptop', 'uia_number' => 'LAP-1', 'status' => 'assigned',
            'category_id' => $category->id, 'unit_of_measure_id' => $unit->id, 'location_id' => $location->id
        ]);

        // Manually assign AssetA to config roles
        \App\Models\AssetAssignment::create([
            'asset_id' => $this->assetA->id,
            'user_id' => $this->employee->id,
            'assigned_by' => $this->admin->id
        ]);
    }

    public function test_admin_has_full_asset_access()
    {
        $assets = $this->actingAs($this->admin)->getJson('/api/assets')->json('data.data');
        $this->assertCount(2, $assets);
    }

    public function test_employee_scoped_to_own()
    {
        $assets = $this->actingAs($this->employee)->getJson('/api/assets')->json('data.data');
        $this->assertCount(1, $assets);
        $this->assertEquals($this->assetA->id, $assets[0]['id']);
        
        // Ensure 403 on show for unowned
        $this->actingAs($this->employee)->getJson("/api/assets/{$this->assetB->id}")->assertStatus(403);
    }

    public function test_auditor_scoped_to_own()
    {
        $assets = $this->actingAs($this->auditor)->getJson('/api/assets')->json('data.data');
        $this->assertCount(0, $assets); // Owns nothing
    }
}
