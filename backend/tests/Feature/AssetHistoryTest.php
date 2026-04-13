<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Asset;
use App\Models\AssetAssignment;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Role;
use App\Models\Permission;

/**
 * Validates history log integrity and asset lifecycle using the unified
 * PUT /api/assets/{id}/status endpoint (replaces old /assign and /return).
 */
class AssetHistoryTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $employee;
    protected $asset;
    protected $dept;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'Tech']);
        $bldg       = Building::firstOrCreate(['name' => 'Block A'], ['department_id' => $this->dept->id]);
        $lvl        = Level::firstOrCreate(['name' => 'L1'],         ['building_id'   => $bldg->id]);

        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User',
            'email' => 'admin@hist.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@hist.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
            'manager_id'    => $this->admin->id,
        ]);

        // Admin: asset.change_status (scope all) + asset.view + asset.create + asset.history.view
        $adminRole   = Role::firstOrCreate(['name' => 'admin']);
        $pView       = Permission::firstOrCreate(['code' => 'asset.view']);
        $pCreate     = Permission::firstOrCreate(['code' => 'asset.create']);
        $pChange     = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pHistory    = Permission::firstOrCreate(['code' => 'asset.history.view']);
        $pViewOwn    = Permission::firstOrCreate(['code' => 'asset.view.own']);
        $pHistOwn    = Permission::firstOrCreate(['code' => 'asset.history.view.own']);

        $empRole = Role::firstOrCreate(['name' => 'employee']);

        $adminRole->permissions()->syncWithoutDetaching([$pView->id, $pCreate->id, $pChange->id, $pHistory->id]);
        $empRole->permissions()->syncWithoutDetaching([$pViewOwn->id, $pHistOwn->id]);

        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
        $this->employee->roles()->syncWithoutDetaching([$empRole->id]);

        $cat  = Category::firstOrCreate(['name' => 'Hardware']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'Unit'], ['abbreviation' => 'u']);
        $loc  = Location::firstOrCreate(['name' => 'Lab 1'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name'               => 'Test Laptop',
            'uia_number'         => 'UIA-HIST-001',
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
    }

    // ── 1. STATUS NON-NULL AFTER CREATION ─────────────────────────────────

    public function test_asset_status_is_not_null_after_creation(): void
    {
        $cat  = Category::first();
        $unit = UnitOfMeasure::first();
        $loc  = Location::first();

        $response = $this->actingAs($this->admin)->postJson('/api/assets', [
            'name'               => 'Brand New Laptop',
            'uia_number'         => 'UIA-NEW-' . uniqid(),
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);

        $response->assertStatus(201);
        $this->assertNotNull($response->json('data.status'), 'Status must not be null after creation');
        $this->assertEquals('available', $response->json('data.status'));
    }

    // ── 2. STATUS ENDPOINT RETURNS NON-NULL ASSET ─────────────────────────

    public function test_status_endpoint_returns_asset_data(): void
    {
        $response = $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance']);

        $response->assertStatus(200);
        $this->assertNotNull($response->json('data'), 'Status response data must not be null');
        $this->assertEquals('maintenance', $response->json('data.status'));
    }

    // ── 3. STATUS ENDPOINT REFLECTS NEW STATUS ────────────────────────────

    public function test_status_change_to_assigned_reflects_in_response(): void
    {
        $response = $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->employee->id,
            ]);

        $response->assertStatus(200);
        $this->assertEquals('assigned', $response->json('data.status'));
    }

    // ── 4. HISTORY ENDPOINT STRUCTURE ─────────────────────────────────────

    public function test_history_endpoint_returns_correct_structure(): void
    {
        // Trigger a history entry via status change
        $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance']);

        $response = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history");

        $response->assertStatus(200);

        $logs = $response->json('data');
        $this->assertNotEmpty($logs, 'History must contain at least one entry');

        $first = $logs[0];
        $this->assertArrayHasKey('action',       $first);
        $this->assertArrayHasKey('timestamp',    $first);
        $this->assertArrayHasKey('performed_by', $first);
        $this->assertContains($first['action'], ['status_changed', 'created']);
    }

    // ── 5. HISTORY VISIBILITY — EMPLOYEE OWN ONLY ─────────────────────────

    public function test_employee_can_view_own_asset_history(): void
    {
        // Create an assignment so employee "owns" it
        AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->employee->id,
            'assigned_by' => $this->admin->id,
        ]);

        $response = $this->actingAs($this->employee)
            ->getJson("/api/assets/{$this->asset->id}/history");

        $response->assertStatus(200);
    }

    public function test_employee_cannot_view_unassigned_asset_history(): void
    {
        // No assignment — employee should be blocked
        $this->actingAs($this->employee)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(403);
    }

    // ── 6. FULL LIFECYCLE INTEGRITY TEST ──────────────────────────────────

    public function test_full_lifecycle_create_status_change_history(): void
    {
        $cat  = Category::first();
        $unit = UnitOfMeasure::first();
        $loc  = Location::first();

        // 1. Create
        $createResp = $this->actingAs($this->admin)->postJson('/api/assets', [
            'name'               => 'Lifecycle Asset',
            'uia_number'         => 'UIA-LIFE-' . uniqid(),
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
        $createResp->assertStatus(201);
        $this->assertEquals('available', $createResp->json('data.status'));

        $assetId = $createResp->json('data.id');

        // 2. Assign (status → assigned)
        $assignResp = $this->actingAs($this->admin)
            ->putJson("/api/assets/{$assetId}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->employee->id,
            ]);
        $assignResp->assertStatus(200);
        $this->assertEquals('assigned', $assignResp->json('data.status'));

        // 3. Return (status → available)
        $returnResp = $this->actingAs($this->admin)
            ->putJson("/api/assets/{$assetId}/status", ['status' => 'available']);
        $returnResp->assertStatus(200);
        $this->assertEquals('available', $returnResp->json('data.status'));
        $this->assertNotNull($returnResp->json('data'));

        // 4. History
        $histResp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$assetId}/history");
        $histResp->assertStatus(200);

        $actions = collect($histResp->json('data'))->pluck('action')->toArray();
        $this->assertContains('created',        $actions, 'History must contain created entry');
        $this->assertContains('status_changed', $actions, 'History must contain status_changed entries');

        // 5. Final DB state
        $this->assertDatabaseHas('assets', ['id' => $assetId, 'status' => 'available']);
    }
}
