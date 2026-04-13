<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Asset;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;

/**
 * Tests PUT /api/assets/{id}/status:
 *  - Valid transitions for each ENUM value
 *  - Same-status transition rejected (422)
 *  - Invalid status string rejected (422)
 *  - History log contains previous + new status
 *  - Open assignment is closed on transition away from 'assigned'
 *  - Unauthorized access blocked (403)
 *  - allowed_statuses restriction in service layer
 */
class AssetStatusChangeTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;
    protected Asset $asset;
    protected Department $dept;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'Status-Test']);
        $bldg = Building::firstOrCreate(['name' => 'ST-Block'], ['department_id' => $this->dept->id]);
        $lvl  = Level::firstOrCreate(['name' => 'ST-L1'],      ['building_id'   => $bldg->id]);

        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'ST',
            'email' => 'admin@status.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $adminRole   = Role::firstOrCreate(['name' => 'admin']);
        $pChange     = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pView       = Permission::firstOrCreate(['code' => 'asset.view']);
        $adminRole->permissions()->syncWithoutDetaching([$pChange->id, $pView->id]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        $cat  = Category::firstOrCreate(['name' => 'ST-Cat']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'ST-Unit'], ['abbreviation' => 'stu']);
        $loc  = Location::firstOrCreate(['name' => 'ST-Room'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name'               => 'Status Test Asset',
            'uia_number'         => 'UIA-STATUS-001',
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
    }

    private function putStatus(string $status, ?string $notes = null): \Illuminate\Testing\TestResponse
    {
        $payload = ['status' => $status];
        if ($notes) $payload['notes'] = $notes;

        return $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", $payload);
    }

    // ── Valid transitions ──────────────────────────────────────────────────

    public function test_change_status_to_maintenance(): void
    {
        $this->putStatus('maintenance')->assertStatus(200)
            ->assertJsonPath('data.status', 'maintenance');

        $this->assertDatabaseHas('assets', ['id' => $this->asset->id, 'status' => 'maintenance']);
    }

    public function test_change_status_to_lost(): void
    {
        $this->putStatus('lost')->assertStatus(200)
            ->assertJsonPath('data.status', 'lost');
    }

    public function test_change_status_to_writtenOff(): void
    {
        $this->putStatus('writtenOff')->assertStatus(200)
            ->assertJsonPath('data.status', 'writtenOff');
    }

    public function test_change_status_back_to_available(): void
    {
        $this->putStatus('maintenance');
        $this->putStatus('available')->assertStatus(200)
            ->assertJsonPath('data.status', 'available');
    }

    // ── Same-status rejection ─────────────────────────────────────────────

    public function test_same_status_transition_returns_422(): void
    {
        // Asset starts as 'available'
        $this->putStatus('available')->assertStatus(422)
            ->assertJsonPath('success', false);
    }

    // ── Invalid status string ─────────────────────────────────────────────

    public function test_invalid_status_string_returns_422(): void
    {
        $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'broken'])
            ->assertStatus(422);
    }

    // ── History log is written ─────────────────────────────────────────────

    public function test_history_log_contains_status_change(): void
    {
        $this->putStatus('maintenance', 'Annual servicing');

        $histResp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history");

        $histResp->assertStatus(200);
        $actions = collect($histResp->json('data'))->pluck('action')->toArray();
        $this->assertContains('status_changed', $actions, 'History must record status_changed');

        $entry = collect($histResp->json('data'))->firstWhere('action', 'status_changed');
        $this->assertStringContainsString('available', $entry['notes']);
        $this->assertStringContainsString('maintenance', $entry['notes']);
    }

    // ── Open assignment is closed on de-assignment ─────────────────────────

    public function test_open_assignment_closed_when_moving_away_from_assigned(): void
    {
        // Put asset into assigned state manually
        $this->asset->status = 'assigned';
        $this->asset->save();

        $employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'ST',
            'email' => 'emp@status.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        \App\Models\AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $employee->id,
            'assigned_by' => $this->admin->id,
        ]);

        $this->assertDatabaseHas('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'returned_at' => null,
        ]);

        // Change to maintenance — should close the assignment
        $this->putStatus('maintenance')->assertStatus(200);

        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'returned_at' => null,
        ]);
    }

    // ── Unauthorized access ────────────────────────────────────────────────

    public function test_user_without_permission_cannot_change_status(): void
    {
        $noPermsUser = User::create([
            'first_name' => 'None', 'last_name' => 'Perms',
            'email' => 'noperms@status.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->actingAs($noPermsUser)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'lost'])
            ->assertStatus(403);
    }

    // ── allowed_statuses restriction (service-layer) ───────────────────────

    public function test_service_rejects_status_not_in_allowed_list(): void
    {
        $service = app(\App\Services\AssetService::class);

        $this->expectException(\InvalidArgumentException::class);
        $this->expectExceptionMessage("not permitted");

        $service->changeStatus(
            $this->asset,
            'lost',
            $this->admin,
            null,             // notes
            'all',            // scope (all = bypass scope-guard, test allowed_statuses)
            ['available', 'maintenance']  // 'lost' is NOT in the allowed list
        );
    }
}
