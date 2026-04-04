<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Asset;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Role;
use App\Models\Permission;

/**
 * Validates:
 *  - GET /api/assets/{asset}/history returns correct log entries
 *  - POST /api/assets stores with non-null status
 *  - POST /api/assets/{id}/return returns asset data (not null)
 *  - POST /api/assets/{id}/assign reflects user in response
 *  - Full lifecycle: Create → Assign → Return → History → Validate state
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
        ]);

        // Roles & permissions
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $empRole   = Role::firstOrCreate(['name' => 'employee']);

        $pView       = Permission::firstOrCreate(['code' => 'asset.view']);
        $pCreate     = Permission::firstOrCreate(['code' => 'asset.create']);
        $pAssign     = Permission::firstOrCreate(['code' => 'asset.assign']);
        $pReturn     = Permission::firstOrCreate(['code' => 'asset.return']);
        $pHistory    = Permission::firstOrCreate(['code' => 'asset.history.view']);
        $pViewOwn    = Permission::firstOrCreate(['code' => 'asset.view.own']);
        $pHistOwn    = Permission::firstOrCreate(['code' => 'asset.history.view.own']);

        $adminRole->permissions()->syncWithoutDetaching([
            $pView->id, $pCreate->id, $pAssign->id, $pReturn->id, $pHistory->id,
        ]);
        $empRole->permissions()->syncWithoutDetaching([$pViewOwn->id, $pHistOwn->id]);

        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
        $this->employee->roles()->syncWithoutDetaching([$empRole->id]);

        // Base asset dependencies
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

    // ── 2. ASSIGNMENT REFLECTS USER IN RESPONSE ────────────────────────────

    public function test_assign_returns_asset_with_user_embedded(): void
    {
        $response = $this->actingAs($this->admin)
            ->postJson("/api/assets/{$this->asset->id}/assign", [
                'user_id' => $this->employee->id,
                'note'    => 'Assigned for testing',
            ]);

        $response->assertStatus(200);

        // The response data must contain assignments with the user
        $assignments = $response->json('data.assignments');
        $this->assertNotEmpty($assignments, 'Assignments must be present in response');

        $assignedUserId = $assignments[0]['user']['id'] ?? null;
        $this->assertEquals($this->employee->id, $assignedUserId);
    }

    // ── 3. RETURN ENDPOINT RETURNS ASSET DATA (NOT NULL) ───────────────────

    public function test_return_response_is_not_null(): void
    {
        // First assign
        $this->actingAs($this->admin)->postJson("/api/assets/{$this->asset->id}/assign", [
            'user_id' => $this->employee->id,
        ]);
        $this->asset->refresh();
        $this->assertEquals('assigned', $this->asset->status);

        // Then return
        $response = $this->actingAs($this->admin)
            ->postJson("/api/assets/{$this->asset->id}/return");

        $response->assertStatus(200);
        $this->assertNotNull($response->json('data'),           'Return data must not be null');
        $this->assertEquals('available', $response->json('data.status'), 'Status must be available after return');
    }

    // ── 4. HISTORY ENDPOINT STRUCTURE ─────────────────────────────────────

    public function test_history_endpoint_returns_correct_structure(): void
    {
        // Trigger at least one history entry via assignment
        $this->actingAs($this->admin)->postJson("/api/assets/{$this->asset->id}/assign", [
            'user_id' => $this->employee->id,
        ]);

        $response = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history");

        $response->assertStatus(200);

        $logs = $response->json('data');
        $this->assertNotEmpty($logs, 'History must contain at least one entry');

        $first = $logs[0];
        $this->assertArrayHasKey('action',       $first);
        $this->assertArrayHasKey('timestamp',    $first);
        $this->assertArrayHasKey('performed_by', $first);
        $this->assertEquals('assigned', $first['action']);
    }

    // ── 5. HISTORY VISIBILITY — EMPLOYEE OWN ONLY ─────────────────────────

    public function test_employee_can_view_own_asset_history(): void
    {
        // Assign to employee first
        $this->actingAs($this->admin)->postJson("/api/assets/{$this->asset->id}/assign", [
            'user_id' => $this->employee->id,
        ]);

        $response = $this->actingAs($this->employee)
            ->getJson("/api/assets/{$this->asset->id}/history");

        $response->assertStatus(200);
    }

    public function test_employee_cannot_view_unassigned_asset_history(): void
    {
        // No assignment, employee should be blocked
        $this->actingAs($this->employee)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(403);
    }

    // ── 6. FULL LIFECYCLE INTEGRITY TEST ──────────────────────────────────

    public function test_full_lifecycle_create_assign_return_history(): void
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

        // 2. Assign
        $assignResp = $this->actingAs($this->admin)->postJson("/api/assets/{$assetId}/assign", [
            'user_id' => $this->employee->id,
        ]);
        $assignResp->assertStatus(200);
        $this->assertEquals('assigned', $assignResp->json('data.status'));

        // 3. Verify assignment is embedded
        $this->assertNotEmpty($assignResp->json('data.assignments'));

        // 4. Return
        $returnResp = $this->actingAs($this->admin)
            ->postJson("/api/assets/{$assetId}/return", ['notes' => 'Good condition']);
        $returnResp->assertStatus(200);
        $this->assertEquals('available', $returnResp->json('data.status'));
        $this->assertNotNull($returnResp->json('data'));

        // 5. History
        $histResp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$assetId}/history");
        $histResp->assertStatus(200);

        $actions = collect($histResp->json('data'))->pluck('action')->toArray();
        $this->assertContains('created',  $actions, 'History must contain created entry');
        $this->assertContains('assigned', $actions, 'History must contain assigned entry');

        // 6. Final DB state
        $this->assertDatabaseHas('assets', ['id' => $assetId, 'status' => 'available']);
    }
}
