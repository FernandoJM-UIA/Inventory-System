<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\WithFaker;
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
use Illuminate\Support\Facades\DB;

class AssetWorkflowTest extends TestCase
{
    use RefreshDatabase;
    
    protected $admin;
    protected $employee;
    protected $supervisor;
    
    protected function setUp(): void
    {
        parent::setUp();
        
        // Seed core models manually to not rely on slow complete DB seeds
        $dept = Department::firstOrCreate(['name' => 'IT']);
        $bldg = Building::firstOrCreate(['name' => 'HQ'], ['department_id' => $dept->id]);
        $lvl = Level::firstOrCreate(['name' => 'Floor 1'], ['building_id' => $bldg->id]);
        
        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User', 
            'email' => 'admin@test.com', 'password' => 'password', 
            'department_id' => $dept->id
        ]);
        $this->supervisor = User::create([
            'first_name' => 'Sup', 'last_name' => 'User', 
            'email' => 'sup@test.com', 'password' => 'password', 
            'department_id' => $dept->id
        ]);
        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User', 
            'email' => 'emp@test.com', 'password' => 'password', 
            'department_id' => $dept->id, 'manager_id' => $this->supervisor->id
        ]);
        
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $supRole = Role::firstOrCreate(['name' => 'supervisor']);
        $empRole = Role::firstOrCreate(['name' => 'employee']);
        
        $pCreate = Permission::firstOrCreate(['code' => 'asset.create']);
        $pAssign = Permission::firstOrCreate(['code' => 'asset.assign']);
        $pReturn = Permission::firstOrCreate(['code' => 'asset.return']);
        $pView = Permission::firstOrCreate(['code' => 'asset.view']);
        $pViewOwn = Permission::firstOrCreate(['code' => 'asset.view.own']);
        
        $adminRole->permissions()->syncWithoutDetaching([$pCreate->id, $pAssign->id, $pView->id, $pReturn->id]);
        $supRole->permissions()->syncWithoutDetaching([$pAssign->id, $pReturn->id, $pView->id]);
        $empRole->permissions()->syncWithoutDetaching([$pViewOwn->id]);
        
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);
        $this->employee->roles()->syncWithoutDetaching([$empRole->id]);
    }
    
    public function test_full_asset_workflow_and_rbac_scoping()
    {
        // Setup Asset Dependencies
        $category = Category::firstOrCreate(['name' => 'Electronics']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'Piece'], ['abbreviation' => 'pc']);
        
        // Using fake locations
        $bldg = Building::first();
        $lvl = Level::firstOrCreate(['name' => 'Floor X'], ['building_id' => $bldg->id]);
        $location = Location::firstOrCreate(['name' => 'StoreRoom'], ['level_id' => $lvl->id]);
        
        $payload = [
            'name' => 'MacBook Pro',
            'serial_number' => 'MBP-123',
            'uia_number' => 'UIA-001',
            'category_id' => $category->id,
            'unit_of_measure_id' => $unit->id,
            'location_id' => $location->id,
            'note' => 'Test Note'
        ];

        // 1. Employee tries create -> 403
        $this->actingAs($this->employee)
            ->postJson('/api/assets', $payload)
            ->assertStatus(403);
            
        // 2. Admin creates asset -> success
        $response = $this->actingAs($this->admin)
            ->postJson('/api/assets', $payload)
            ->assertStatus(201);
            
        $asset = Asset::where('uia_number', 'UIA-001')->first();
        $this->assertNotNull($asset);
        $this->assertEquals('available', $asset->status);
        
        // 3. Admin assigns asset -> success
        $this->actingAs($this->admin)
            ->postJson("/api/assets/{$asset->id}/assign", [
                'user_id' => $this->employee->id,
                'return_deadline' => now()->addDays(30)->toIso8601String()
            ])
            ->assertStatus(200);
            
        $asset->refresh();
        $this->assertEquals('assigned', $asset->status); // DB trigger handled this
        
        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $asset->id,
            'user_id' => $this->employee->id
        ]);
        
        // 4. Employee views assets -> only own
        $empAssets = $this->actingAs($this->employee)
            ->getJson('/api/assets')
            ->assertStatus(200)
            ->json('data.data');
            
        $this->assertCount(1, $empAssets);
        $this->assertEquals($asset->id, $empAssets[0]['id']);
        
        // 5. Supervisor views assets -> all (via global asset.view)
        $supAssets = $this->actingAs($this->supervisor)
            ->getJson('/api/assets')
            ->assertStatus(200)
            ->json('data.data');
            
        $this->assertCount(1, $supAssets); // Even though it's their team's, they see all
        
        // 6. Return asset -> status updated
        $this->actingAs($this->supervisor)
            ->postJson("/api/assets/{$asset->id}/return", [
                'notes' => 'Returned successfully'
            ])
            ->assertStatus(200);
            
        $asset->refresh();
        $this->assertEquals('available', $asset->status);
        
        // 7. History logs created (Create, Assign, Return = 3)
        $this->assertDatabaseCount('asset_history_logs', 3);
        $this->assertDatabaseHas('asset_history_logs', [
            'asset_id' => $asset->id,
            'action' => 'assigned'
        ]);
    }
}
