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
use App\Models\AssetAssignment;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;

/**
 * Context-aware assignment tests for PUT /api/assets/{id}/status.
 *
 * Verifies that transitioning to 'assigned' status requires a valid
 * assigned_to user and creates the correct AssetAssignment record,
 * while all other transitions remain unaffected.
 *
 * Coverage:
 *   8.1  Assignment transition (valid, missing assigned_to, invalid user)
 *   8.2  Assignment record creation (user_id, assigned_by, deadline)
 *   8.3  Reassignment (A → return → B)
 *   8.4  Return via status (assigned → available, returned_at set)
 *   8.5  Scope enforcement on assigned_to (supervisor cannot assign outside team)
 *   8.6  Invalid payloads (missing assigned_to, non-assigned with assigned_to)
 *   8.7  Full workflow (create → assign → return, history correct)
 */
class AssetAssignmentTransitionTest extends TestCase
{
    use RefreshDatabase;

    protected User       $admin;
    protected User       $supervisor;
    protected User       $teamMember;
    protected User       $outsider;
    protected Asset      $asset;
    protected Department $dept;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'Assign-Test']);
        $bldg = Building::firstOrCreate(['name' => 'AT-Block'],  ['department_id' => $this->dept->id]);
        $lvl  = Level::firstOrCreate(['name' => 'AT-L1'],        ['building_id'   => $bldg->id]);

        // Users
        $this->admin = User::create([
            'first_name' => 'Admin',  'last_name' => 'AT',
            'email' => 'admin@at.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);
        $this->supervisor = User::create([
            'first_name' => 'Sup',   'last_name' => 'AT',
            'email' => 'sup@at.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);
        $this->teamMember = User::create([
            'first_name' => 'Team',  'last_name' => 'AT',
            'email' => 'team@at.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
            'manager_id'    => $this->supervisor->id,
        ]);
        $this->outsider = User::create([
            'first_name' => 'Out',   'last_name' => 'AT',
            'email' => 'out@at.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        // Permissions
        $pChange    = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pView      = Permission::firstOrCreate(['code' => 'asset.view']);
        $pHistory   = Permission::firstOrCreate(['code' => 'asset.history.view']);

        // Admin role: scope=all (via asset.view + no explicit scope override)
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $adminRole->permissions()->syncWithoutDetaching([$pChange->id, $pView->id, $pHistory->id]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        // Supervisor role: scope=team via direct-permission row
        $supRole = Role::firstOrCreate(['name' => 'supervisor']);
        $supRole->permissions()->syncWithoutDetaching([$pChange->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);

        \DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->supervisor->id, 'permission_id' => $pChange->id],
            [
                'effect'     => 'allow',
                'scope'      => 'team',
                'granted_by' => $this->admin->id,
                'updated_at' => now(),
                'created_at' => now(),
            ]
        );

        // Asset
        $cat  = Category::firstOrCreate(['name' => 'AT-Cat']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'AT-Unit'], ['abbreviation' => 'atu']);
        $loc  = Location::firstOrCreate(['name' => 'AT-Room'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name'               => 'Assignment Test Asset',
            'uia_number'         => 'UIA-AT-001',
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
    }

    // ─── Helpers ──────────────────────────────────────────────────────────

    private function putStatus(User $actor, array $payload): \Illuminate\Testing\TestResponse
    {
        return $this->actingAs($actor)
            ->putJson("/api/assets/{$this->asset->id}/status", $payload);
    }

    private function forceAssignTo(User $user): AssetAssignment
    {
        $this->asset->status = 'assigned';
        $this->asset->save();

        return AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $user->id,
            'assigned_by' => $this->admin->id,
        ]);
    }

    // ─── 8.1 Assignment Transition ────────────────────────────────────────

    public function test_assign_with_valid_user_succeeds(): void
    {
        $resp = $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => $this->teamMember->id,
            'notes'       => 'Issued for project',
        ]);

        $resp->assertStatus(200)
             ->assertJsonPath('data.status', 'assigned');

        $this->assertDatabaseHas('assets', ['id' => $this->asset->id, 'status' => 'assigned']);
    }

    public function test_assign_without_assigned_to_returns_422(): void
    {
        $this->putStatus($this->admin, ['status' => 'assigned'])
             ->assertStatus(422)
             ->assertJsonValidationErrors(['assigned_to']);
    }

    public function test_assign_with_nonexistent_user_returns_422(): void
    {
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => '00000000-0000-0000-0000-000000000000',
        ])->assertStatus(422)
          ->assertJsonValidationErrors(['assigned_to']);
    }

    // ─── 8.2 Assignment Record Creation ───────────────────────────────────

    public function test_assignment_record_created_with_correct_fields(): void
    {
        $deadline = now()->addDays(14)->toDateString();

        $this->putStatus($this->admin, [
            'status'          => 'assigned',
            'assigned_to'     => $this->teamMember->id,
            'return_deadline' => $deadline,
            'notes'           => 'Field assignment',
        ])->assertStatus(200);

        $this->assertDatabaseHas('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->teamMember->id,
            'assigned_by' => $this->admin->id,
        ]);

        // Verify deadline was saved
        $assignment = AssetAssignment::where('asset_id', $this->asset->id)->latest()->first();
        $this->assertNotNull($assignment);
        $this->assertEquals($this->teamMember->id, $assignment->user_id);
        $this->assertEquals($this->admin->id, $assignment->assigned_by);
        $this->assertNotNull($assignment->return_deadline);
    }

    public function test_assignment_record_assigned_by_is_actor_not_assignee(): void
    {
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => $this->teamMember->id,
        ])->assertStatus(200);

        $assignment = AssetAssignment::where('asset_id', $this->asset->id)->first();
        $this->assertNotNull($assignment);
        $this->assertEquals($this->admin->id, $assignment->assigned_by,
            'assigned_by must be the actor, not the assignee');
        $this->assertEquals($this->teamMember->id, $assignment->user_id);
    }

    // ─── 8.3 Reassignment ─────────────────────────────────────────────────

    public function test_reassignment_requires_return_first(): void
    {
        // Assign to User A
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => $this->teamMember->id,
        ])->assertStatus(200);

        $this->assertEquals('assigned', $this->asset->fresh()->status);

        // Trying to assign again (same status) → 422
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => $this->outsider->id,
        ])->assertStatus(422);

        // Return the asset first
        $this->putStatus($this->admin, ['status' => 'available'])->assertStatus(200);

        // Now assign to User B succeeds
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => $this->outsider->id,
        ])->assertStatus(200);

        // Previous assignment should be closed
        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->teamMember->id,
            'returned_at' => null,
        ]);

        // New assignment exists
        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $this->asset->id,
            'user_id'  => $this->outsider->id,
        ]);
    }

    // ─── 8.4 Return via Status ────────────────────────────────────────────

    public function test_return_via_status_closes_open_assignment(): void
    {
        // Put into assigned state
        $assignment = $this->forceAssignTo($this->teamMember);

        $this->assertNull($assignment->returned_at);

        // Return via status endpoint
        $this->putStatus($this->admin, ['status' => 'available'])
             ->assertStatus(200)
             ->assertJsonPath('data.status', 'available');

        // Assignment must be closed
        $this->assertNotNull($assignment->fresh()->returned_at,
            'returned_at must be populated after returning the asset');

        // No open assignments remain
        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'returned_at' => null,
        ]);
    }

    public function test_return_sets_correct_asset_status(): void
    {
        $this->forceAssignTo($this->teamMember);

        $this->putStatus($this->admin, ['status' => 'available'])->assertStatus(200);

        $this->assertEquals('available', $this->asset->fresh()->status);
    }

    // ─── 8.5 Scope Enforcement on assigned_to ─────────────────────────────

    public function test_supervisor_team_scope_can_assign_to_team_member(): void
    {
        // teamMember has manager_id = supervisor → within scope
        $this->putStatus($this->supervisor, [
            'status'      => 'assigned',
            'assigned_to' => $this->teamMember->id,
        ])->assertStatus(200);
    }

    public function test_supervisor_team_scope_cannot_assign_to_outsider(): void
    {
        // outsider has no manager_id set to supervisor → outside scope
        $response = $this->putStatus($this->supervisor, [
            'status'      => 'assigned',
            'assigned_to' => $this->outsider->id,
        ]);

        $response->assertStatus(403);
    }

    public function test_supervisor_team_scope_cannot_assign_to_self_team_scope(): void
    {
        // supervisor themselves is not their own direct report
        $response = $this->putStatus($this->supervisor, [
            'status'      => 'assigned',
            'assigned_to' => $this->supervisor->id,
        ]);

        // supervisor->manager_id !== supervisor->id → 403
        $response->assertStatus(403);
    }

    // ─── 8.6 Invalid Payloads ─────────────────────────────────────────────

    public function test_non_assigned_status_with_assigned_to_returns_422(): void
    {
        $this->putStatus($this->admin, [
            'status'      => 'maintenance',
            'assigned_to' => $this->teamMember->id,
        ])->assertStatus(422)
          ->assertJsonValidationErrors(['assigned_to']);
    }

    public function test_non_assigned_status_without_assigned_to_succeeds(): void
    {
        $this->putStatus($this->admin, ['status' => 'maintenance'])
             ->assertStatus(200)
             ->assertJsonPath('data.status', 'maintenance');
    }

    public function test_assigned_without_assigned_to_returns_422(): void
    {
        $this->putStatus($this->admin, ['status' => 'assigned'])
             ->assertStatus(422);
    }

    public function test_assigned_with_invalid_uuid_returns_422(): void
    {
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => 'not-a-uuid',
        ])->assertStatus(422)
          ->assertJsonValidationErrors(['assigned_to']);
    }

    // ─── 8.7 Full Workflow ────────────────────────────────────────────────

    public function test_full_assignment_workflow_with_history(): void
    {
        // 1. Assign to teamMember
        $this->putStatus($this->admin, [
            'status'          => 'assigned',
            'assigned_to'     => $this->teamMember->id,
            'return_deadline' => now()->addDays(7)->toDateString(),
            'notes'           => 'Initial assignment',
        ])->assertStatus(200);

        $this->assertEquals('assigned', $this->asset->fresh()->status);

        $assignment = AssetAssignment::where('asset_id', $this->asset->id)
            ->whereNull('returned_at')->first();
        $this->assertNotNull($assignment);
        $this->assertEquals($this->teamMember->id, $assignment->user_id);
        $this->assertEquals($this->admin->id, $assignment->assigned_by);

        // 2. Return (status → available)
        $this->putStatus($this->admin, ['status' => 'available', 'notes' => 'Returned OK'])
             ->assertStatus(200);

        $this->assertEquals('available', $this->asset->fresh()->status);
        $this->assertNotNull($assignment->fresh()->returned_at);

        // 3. Assign to outsider
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => $this->outsider->id,
        ])->assertStatus(200);

        // 4. History check → 3 status_changed entries (assign, return, assign-again) + 1 created
        $histResp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(200);

        $actions = collect($histResp->json('data'))->pluck('action')->toArray();
        $this->assertContains('status_changed', $actions);

        // Should be exactly 3 status_changed entries: assign → return → reassign
        $changed = array_values(array_filter($actions, fn ($a) => $a === 'status_changed'));
        $this->assertCount(3, $changed, 'Expected 3 status_changed entries: assign + return + reassign');

        // 5. DB integrity
        $this->assertDatabaseHas('assets', ['id' => $this->asset->id, 'status' => 'assigned']);

        // teamMember's assignment is closed
        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->teamMember->id,
            'returned_at' => null,
        ]);

        // outsider has open assignment
        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $this->asset->id,
            'user_id'  => $this->outsider->id,
        ]);

        // Total: 3 assignments created (assign, assign again after return, + initial returned)
        $totalAssignments = AssetAssignment::where('asset_id', $this->asset->id)->count();
        $this->assertEquals(2, $totalAssignments, 'Expected 2 assignment rows total');
    }

    // ─── History log enrichment ────────────────────────────────────────────

    public function test_history_log_contains_assigned_to_information(): void
    {
        $this->putStatus($this->admin, [
            'status'      => 'assigned',
            'assigned_to' => $this->teamMember->id,
            'notes'       => 'Issued for testing',
        ])->assertStatus(200);

        $histResp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(200);

        $entry = collect($histResp->json('data'))->firstWhere('action', 'status_changed');
        $this->assertNotNull($entry, 'History must contain a status_changed entry');
        $this->assertStringContainsString($this->teamMember->email, $entry['notes'],
            'History note must reference the assignee email');
    }
}
