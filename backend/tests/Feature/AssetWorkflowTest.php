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
use Illuminate\Support\Facades\DB;

/**
 * End-to-end workflow test using PUT /api/assets/{id}/status.
 */
class AssetWorkflowTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $employee;
    protected $supervisor;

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
        $this->supervisor = User::create([
            'first_name' => 'Sup', 'last_name' => 'User',
            'email' => 'sup@test.com', 'password' => 'password',
            'department_id' => $dept->id,
        ]);
        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@test.com', 'password' => 'password',
            'department_id' => $dept->id,
            'manager_id'    => $this->supervisor->id,
        ]);

        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $supRole   = Role::firstOrCreate(['name' => 'supervisor']);
        $empRole   = Role::firstOrCreate(['name' => 'employee']);

        $pCreate  = Permission::firstOrCreate(['code' => 'asset.create']);
        $pChange  = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pView    = Permission::firstOrCreate(['code' => 'asset.view']);
        $pViewOwn = Permission::firstOrCreate(['code' => 'asset.view.own']);

        $adminRole->permissions()->syncWithoutDetaching([$pCreate->id, $pChange->id, $pView->id]);
        $supRole->permissions()->syncWithoutDetaching([$pChange->id, $pView->id]);
        $empRole->permissions()->syncWithoutDetaching([$pViewOwn->id]);

        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);
        $this->employee->roles()->syncWithoutDetaching([$empRole->id]);
    }

    public function test_full_asset_workflow_and_rbac_scoping(): void
    {
        $category = Category::firstOrCreate(['name' => 'Electronics']);
        $unit     = UnitOfMeasure::firstOrCreate(['name' => 'Piece'], ['abbreviation' => 'pc']);
        $bldg     = Building::first();
        $lvl      = Level::firstOrCreate(['name' => 'Floor X'], ['building_id' => $bldg->id]);
        $location = Location::firstOrCreate(['name' => 'StoreRoom'], ['level_id' => $lvl->id]);

        $payload = [
            'name'               => 'MacBook Pro',
            'serial_number'      => 'MBP-123',
            'uia_number'         => 'UIA-001',
            'category_id'        => $category->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $location->id,
        ];

        // 1. Employee cannot create → 403
        $this->actingAs($this->employee)->postJson('/api/assets', $payload)->assertStatus(403);

        // 2. Admin creates → 201
        $this->actingAs($this->admin)->postJson('/api/assets', $payload)->assertStatus(201);

        $asset = Asset::where('uia_number', 'UIA-001')->first();
        $this->assertNotNull($asset);
        $this->assertEquals('available', $asset->status);

        // 3. Admin transitions → assigned
        $this->actingAs($this->admin)
            ->putJson("/api/assets/{$asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->employee->id,
            ])
            ->assertStatus(200);

        $asset->refresh();
        $this->assertEquals('assigned', $asset->status);

        // 4. Employee views assets → only own (assigned to them = 1 asset now)
        $empAssets = $this->actingAs($this->employee)
            ->getJson('/api/assets')
            ->assertStatus(200)
            ->json('data.data');
        $this->assertCount(1, $empAssets, 'Employee should see the asset they are assigned to');

        // 5. Supervisor views assets → via asset.view (global)
        $supAssets = $this->actingAs($this->supervisor)
            ->getJson('/api/assets')
            ->assertStatus(200)
            ->json('data.data');
        $this->assertCount(1, $supAssets);

        // 6. Supervisor returns asset (status → available)
        $this->actingAs($this->supervisor)
            ->putJson("/api/assets/{$asset->id}/status", ['status' => 'available'])
            ->assertStatus(200);

        $asset->refresh();
        $this->assertEquals('available', $asset->status);

        // 7. History: created + 2 × status_changed = 3 entries
        $this->assertDatabaseCount('asset_history_logs', 3);
        $this->assertDatabaseHas('asset_history_logs', [
            'asset_id' => $asset->id,
            'action'   => 'status_changed',
        ]);
    }
}
