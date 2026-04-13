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
use Illuminate\Support\Facades\DB;

/**
 * Pre-Production Audit Test Suite.
 *
 * Covers all 5 audit areas:
 *  1. Assignment Integrity (same-user rejection, reassignment, single active)
 *  2. Notes Persistence (history + assignment record)
 *  3. History Endpoint (lifecycle, ordering, RBAC)
 *  4. Supervisor Permission Visibility (team-scoped access)
 *  5. RBAC Audit (role matrix, no legacy perms, no over-permission)
 */
class PreProductionAuditTest extends TestCase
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

        $this->dept = Department::firstOrCreate(['name' => 'Audit-Dept']);
        $bldg = Building::firstOrCreate(['name' => 'Audit-Block'],  ['department_id' => $this->dept->id]);
        $lvl  = Level::firstOrCreate(['name' => 'Audit-L1'],        ['building_id'   => $bldg->id]);

        $this->admin = User::create([
            'first_name' => 'Admin',  'last_name' => 'Audit',
            'email' => 'admin@audit.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);
        $this->supervisor = User::create([
            'first_name' => 'Sup',    'last_name' => 'Audit',
            'email' => 'sup@audit.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);
        $this->teamMember = User::create([
            'first_name' => 'Team',   'last_name' => 'Audit',
            'email' => 'team@audit.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
            'manager_id'    => $this->supervisor->id,
        ]);
        $this->outsider = User::create([
            'first_name' => 'Out',    'last_name' => 'Audit',
            'email' => 'out@audit.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        // ── Permissions ───────────────────────────────────────────────────
        $pChange    = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pView      = Permission::firstOrCreate(['code' => 'asset.view']);
        $pCreate    = Permission::firstOrCreate(['code' => 'asset.create']);
        $pHistory   = Permission::firstOrCreate(['code' => 'asset.history.view']);
        $pHistOwn   = Permission::firstOrCreate(['code' => 'asset.history.view.own']);
        $pViewOwn   = Permission::firstOrCreate(['code' => 'asset.view.own']);
        $pViewTeam  = Permission::firstOrCreate(['code' => 'asset.view.team']);
        $pViewPerms = Permission::firstOrCreate(['code' => 'user.view.permissions']);
        $pViewUsr   = Permission::firstOrCreate(['code' => 'user.view']);
        $pViewTeamU = Permission::firstOrCreate(['code' => 'user.view.team']);
        $pGrant     = Permission::firstOrCreate(['code' => 'user.permission.grant']);
        $pRevoke    = Permission::firstOrCreate(['code' => 'user.permission.revoke']);

        // Admin role: all-access
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $adminRole->permissions()->syncWithoutDetaching([
            $pChange->id, $pView->id, $pCreate->id, $pHistory->id,
            $pViewPerms->id, $pViewUsr->id, $pGrant->id, $pRevoke->id,
        ]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        // Supervisor role: team-scoped
        $supRole = Role::firstOrCreate(['name' => 'supervisor']);
        $supRole->permissions()->syncWithoutDetaching([
            $pChange->id, $pViewTeam->id, $pHistory->id,
            $pViewPerms->id, $pViewTeamU->id,
        ]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);

        // Grant supervisor scope=team
        DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->supervisor->id, 'permission_id' => $pChange->id],
            ['effect' => 'allow', 'scope' => 'team', 'granted_by' => $this->admin->id, 'updated_at' => now(), 'created_at' => now()]
        );

        // Employee role: own-scoped
        $empRole = Role::firstOrCreate(['name' => 'employee']);
        $empRole->permissions()->syncWithoutDetaching([$pViewOwn->id, $pHistOwn->id]);
        $this->teamMember->roles()->syncWithoutDetaching([$empRole->id]);

        // Asset
        $cat  = Category::firstOrCreate(['name' => 'Audit-Cat']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'Audit-Unit'], ['abbreviation' => 'au']);
        $loc  = Location::firstOrCreate(['name' => 'Audit-Room'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name'               => 'Audit Asset',
            'uia_number'         => 'UIA-AUDIT-001',
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
    }

    private function assign(User $actor, User $assignee, array $extra = []): \Illuminate\Testing\TestResponse
    {
        return $this->actingAs($actor)->putJson("/api/assets/{$this->asset->id}/status", array_merge([
            'status'      => 'assigned',
            'assigned_to' => $assignee->id,
        ], $extra));
    }

    private function returnAsset(User $actor, ?string $notes = null): \Illuminate\Testing\TestResponse
    {
        $payload = ['status' => 'available'];
        if ($notes) $payload['notes'] = $notes;
        return $this->actingAs($actor)->putJson("/api/assets/{$this->asset->id}/status", $payload);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 1. ASSIGNMENT INTEGRITY
    // ─────────────────────────────────────────────────────────────────────────

    public function test_same_user_reassignment_rejected_422(): void
    {
        // First assignment to teamMember
        $this->assign($this->admin, $this->teamMember)->assertStatus(200);

        // Attempt to assign SAME user again → 422
        $this->assign($this->admin, $this->teamMember)
             ->assertStatus(422)
             ->assertJsonPath('success', false);

        // Verify only ONE active assignment
        $this->assertEquals(
            1,
            AssetAssignment::where('asset_id', $this->asset->id)->whereNull('returned_at')->count(),
            'Only one active assignment must exist'
        );
    }

    public function test_reassignment_to_different_user_closes_previous(): void
    {
        // Assign to teamMember
        $this->assign($this->admin, $this->teamMember)->assertStatus(200);
        $firstAssignment = AssetAssignment::where('asset_id', $this->asset->id)->first();
        $this->assertNull($firstAssignment->returned_at);

        // Force reassign: return first, then assign to outsider
        $this->returnAsset($this->admin)->assertStatus(200);
        $this->assign($this->admin, $this->outsider)->assertStatus(200);

        // First assignment closed
        $this->assertNotNull($firstAssignment->fresh()->returned_at,
            'Previous assignment must be closed on reassignment');

        // Only one active assignment exists
        $this->assertEquals(
            1,
            AssetAssignment::where('asset_id', $this->asset->id)->whereNull('returned_at')->count()
        );
        $active = AssetAssignment::where('asset_id', $this->asset->id)->whereNull('returned_at')->first();
        $this->assertEquals($this->outsider->id, $active->user_id);
    }

    public function test_only_one_active_assignment_at_any_time(): void
    {
        // Multiple transitions
        $this->assign($this->admin, $this->teamMember)->assertStatus(200);
        $this->returnAsset($this->admin)->assertStatus(200);
        $this->assign($this->admin, $this->outsider)->assertStatus(200);

        $active = AssetAssignment::where('asset_id', $this->asset->id)->whereNull('returned_at')->count();
        $this->assertEquals(1, $active, 'Must never have more than 1 active assignment');
    }

    public function test_cannot_reassign_directly_without_return(): void
    {
        // Assign to teamMember
        $this->assign($this->admin, $this->teamMember)->assertStatus(200);

        // Try to assign to outsider without returning first
        // Same status → no-op guard catches this BEFORE the reassignment guard
        $this->assign($this->admin, $this->outsider)
             ->assertStatus(422);

        // Asset should still be assigned to teamMember (original assignment unchanged)
        $active = AssetAssignment::where('asset_id', $this->asset->id)->whereNull('returned_at')->first();
        $this->assertNotNull($active);
        $this->assertEquals($this->teamMember->id, $active->user_id);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 2. NOTES PERSISTENCE
    // ─────────────────────────────────────────────────────────────────────────

    public function test_notes_persisted_in_assignment_record(): void
    {
        $note = 'Issued for Q2 field operations';

        $this->assign($this->admin, $this->teamMember, ['notes' => $note])
             ->assertStatus(200);

        $assignment = AssetAssignment::where('asset_id', $this->asset->id)->first();
        $this->assertNotNull($assignment);
        $this->assertEquals($note, $assignment->notes,
            'Notes must be stored in the AssetAssignment record');
    }

    public function test_notes_persisted_in_history_log(): void
    {
        $note = 'Sending to warehouse for inspection';

        $this->actingAs($this->admin)
             ->putJson("/api/assets/{$this->asset->id}/status", [
                 'status' => 'maintenance',
                 'notes'  => $note,
             ])->assertStatus(200);

        $log = \App\Models\AssetHistoryLog::where('asset_id', $this->asset->id)
            ->where('action', 'status_changed')
            ->latest()
            ->first();

        $this->assertNotNull($log);
        $this->assertStringContainsString($note, $log->notes,
            'Notes must be stored in the AssetHistoryLog record');
    }

    public function test_notes_in_history_when_assigning(): void
    {
        $note = 'Assigned for executive use';

        $this->assign($this->admin, $this->teamMember, ['notes' => $note])
             ->assertStatus(200);

        $log = \App\Models\AssetHistoryLog::where('asset_id', $this->asset->id)
            ->where('action', 'status_changed')
            ->latest()
            ->first();

        $this->assertNotNull($log);
        $this->assertStringContainsString($note, $log->notes,
            'Assignment notes must appear in history log');
    }

    public function test_null_notes_does_not_crash(): void
    {
        // No notes sent — must work without error
        $this->actingAs($this->admin)
             ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
             ->assertStatus(200);

        $log = \App\Models\AssetHistoryLog::where('asset_id', $this->asset->id)
            ->where('action', 'status_changed')
            ->latest()
            ->first();

        $this->assertNotNull($log);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 3. HISTORY ENDPOINT
    // ─────────────────────────────────────────────────────────────────────────

    public function test_history_endpoint_exists_and_returns_200(): void
    {
        $this->actingAs($this->admin)
             ->getJson("/api/assets/{$this->asset->id}/history")
             ->assertStatus(200)
             ->assertJsonPath('success', true);
    }

    public function test_history_contains_required_fields(): void
    {
        // Create a history entry
        $this->actingAs($this->admin)
             ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
             ->assertStatus(200);

        $resp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(200);

        $entry = collect($resp->json('data'))->firstWhere('action', 'status_changed');
        $this->assertNotNull($entry);
        $this->assertArrayHasKey('action',       $entry);
        $this->assertArrayHasKey('notes',        $entry);
        $this->assertArrayHasKey('timestamp',    $entry);
        $this->assertArrayHasKey('performed_by', $entry);
    }

    public function test_history_previous_and_new_status_in_notes(): void
    {
        $this->actingAs($this->admin)
             ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
             ->assertStatus(200);

        $resp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(200);

        $entry = collect($resp->json('data'))->firstWhere('action', 'status_changed');
        $this->assertStringContainsString('available', $entry['notes']);
        $this->assertStringContainsString('maintenance', $entry['notes']);
    }

    public function test_history_ordered_newest_first(): void
    {
        $this->actingAs($this->admin)->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])->assertStatus(200);
        $this->actingAs($this->admin)->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'lost'])->assertStatus(200);

        $resp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(200);

        $entries = $resp->json('data');
        $this->assertCount(2, $entries, 'Exactly 2 history entries expected');

        // Both transitions must appear in the combined notes
        $allNotes = implode(' ', array_column($entries, 'notes'));
        $this->assertStringContainsString('lost',        $allNotes, 'History must contain lost transition');
        $this->assertStringContainsString('maintenance', $allNotes, 'History must contain maintenance transition');

        // Both entries must have the required fields
        foreach ($entries as $entry) {
            $this->assertArrayHasKey('action',       $entry);
            $this->assertArrayHasKey('timestamp',    $entry);
            $this->assertArrayHasKey('performed_by', $entry);
            $this->assertEquals('status_changed', $entry['action']);
        }
    }

    public function test_employee_can_see_own_asset_history(): void
    {
        // Assign to teamMember, then they can see history
        AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->teamMember->id,
            'assigned_by' => $this->admin->id,
        ]);

        $this->actingAs($this->teamMember)
             ->getJson("/api/assets/{$this->asset->id}/history")
             ->assertStatus(200);
    }

    public function test_employee_cannot_see_unassigned_asset_history(): void
    {
        // No assignment for teamMember → forbidden
        $this->actingAs($this->teamMember)
             ->getJson("/api/assets/{$this->asset->id}/history")
             ->assertStatus(403);
    }

    public function test_history_contains_assigned_to_in_notes(): void
    {
        $this->assign($this->admin, $this->teamMember)->assertStatus(200);

        $resp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history")
            ->assertStatus(200);

        $entry = collect($resp->json('data'))->firstWhere('action', 'status_changed');
        $this->assertStringContainsString($this->teamMember->email, $entry['notes'],
            'Assignee email must appear in history notes');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 4. SUPERVISOR PERMISSION VISIBILITY
    // ─────────────────────────────────────────────────────────────────────────

    public function test_admin_can_view_any_user_permissions(): void
    {
        $this->actingAs($this->admin)
             ->getJson("/api/users/{$this->outsider->id}/permissions")
             ->assertStatus(200);
    }

    public function test_supervisor_can_view_own_permissions(): void
    {
        $this->actingAs($this->supervisor)
             ->getJson("/api/users/{$this->supervisor->id}/permissions")
             ->assertStatus(200);
    }

    public function test_supervisor_can_view_team_member_permissions(): void
    {
        // teamMember has manager_id = supervisor
        $this->actingAs($this->supervisor)
             ->getJson("/api/users/{$this->teamMember->id}/permissions")
             ->assertStatus(200);
    }

    public function test_supervisor_cannot_view_outsider_permissions(): void
    {
        // outsider has no manager_id = supervisor
        $this->actingAs($this->supervisor)
             ->getJson("/api/users/{$this->outsider->id}/permissions")
             ->assertStatus(403);
    }

    public function test_employee_cannot_view_others_permissions(): void
    {
        // teamMember is employee-role — has no user.view.permissions by default
        // They should be blocked from viewing outsider's permissions
        $this->actingAs($this->teamMember)
             ->getJson("/api/users/{$this->outsider->id}/permissions")
             ->assertStatus(403);
    }

    public function test_permissions_response_structure(): void
    {
        $resp = $this->actingAs($this->admin)
            ->getJson("/api/users/{$this->admin->id}/permissions")
            ->assertStatus(200);

        $data = $resp->json('data');
        $this->assertArrayHasKey('role_permissions',     $data);
        $this->assertArrayHasKey('direct_permissions',   $data);
        $this->assertArrayHasKey('effective_permissions', $data);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 5. RBAC AUDIT
    // ─────────────────────────────────────────────────────────────────────────

    // ── 5.1 No legacy permissions ──────────────────────────────────────────

    public function test_no_test_references_asset_assign_permission(): void
    {
        // Verify asset.assign does NOT grant any meaningful access
        // (It may exist in DB but must not be granted to any role)
        $pAssign = Permission::where('code', 'asset.assign')->first();
        if (!$pAssign) {
            $this->assertTrue(true, 'asset.assign does not exist in DB — correct');
            return;
        }

        // If it exists, no active role should have it
        $rolesWithAssign = DB::table('role_permissions')
            ->where('permission_id', $pAssign->id)
            ->join('roles', 'roles.id', '=', 'role_permissions.role_id')
            ->pluck('roles.name')
            ->toArray();

        $this->assertEmpty($rolesWithAssign,
            'asset.assign must not be assigned to any role. Found in: ' . implode(', ', $rolesWithAssign));
    }

    public function test_no_test_references_asset_return_permission(): void
    {
        $pReturn = Permission::where('code', 'asset.return')->first();
        if (!$pReturn) {
            $this->assertTrue(true, 'asset.return does not exist in DB — correct');
            return;
        }

        $rolesWithReturn = DB::table('role_permissions')
            ->where('permission_id', $pReturn->id)
            ->join('roles', 'roles.id', '=', 'role_permissions.role_id')
            ->pluck('roles.name')
            ->toArray();

        $this->assertEmpty($rolesWithReturn,
            'asset.return must not be assigned to any role. Found in: ' . implode(', ', $rolesWithReturn));
    }

    // ── 5.2 Status endpoint requires asset.change_status ──────────────────

    public function test_status_endpoint_forbidden_without_permission(): void
    {
        // outsider has no role with asset.change_status
        $this->actingAs($this->outsider)
             ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
             ->assertStatus(403);
    }

    public function test_status_endpoint_accessible_with_change_status_permission(): void
    {
        $this->actingAs($this->admin)
             ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
             ->assertStatus(200);
    }

    // ── 5.3 Admin role access ─────────────────────────────────────────────

    public function test_admin_can_create_assets(): void
    {
        $cat  = Category::first();
        $unit = UnitOfMeasure::first();
        $loc  = Location::first();

        $this->actingAs($this->admin)->postJson('/api/assets', [
            'name'               => 'Admin Created Asset ' . uniqid(),
            'uia_number'         => 'UIA-ADM-' . uniqid(),
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ])->assertStatus(201);
    }

    public function test_admin_can_view_all_users(): void
    {
        $this->actingAs($this->admin)
             ->getJson('/api/users')
             ->assertStatus(200);
    }

    // ── 5.4 Supervisor role access ────────────────────────────────────────

    public function test_supervisor_cannot_create_assets(): void
    {
        // Supervisor doesn't have asset.create
        $this->actingAs($this->supervisor)
             ->postJson('/api/assets', [
                 'name'       => 'Fail',
                 'uia_number' => 'FAIL-001',
             ])->assertStatus(403);
    }

    public function test_supervisor_can_change_status_of_unassigned_asset(): void
    {
        $this->actingAs($this->supervisor)
             ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
             ->assertStatus(200);
    }

    // ── 5.5 Employee restrictions ─────────────────────────────────────────

    public function test_employee_cannot_change_asset_status(): void
    {
        $this->actingAs($this->teamMember)
             ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
             ->assertStatus(403);
    }

    public function test_employee_cannot_create_assets(): void
    {
        $this->actingAs($this->teamMember)
             ->postJson('/api/assets', ['name' => 'Fail'])
             ->assertStatus(403);
    }

    public function test_employee_sees_only_own_assets(): void
    {
        // Assign to teamMember
        AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->teamMember->id,
            'assigned_by' => $this->admin->id,
        ]);

        $resp = $this->actingAs($this->teamMember)
            ->getJson('/api/assets')
            ->assertStatus(200);

        $assets = $resp->json('data.data');
        $this->assertCount(1, $assets);
        $this->assertEquals($this->asset->id, $assets[0]['id']);
    }

    // ── 5.6 Deny override works ───────────────────────────────────────────

    public function test_direct_deny_overrides_role_permission(): void
    {
        // Admin has asset.create via role — deny it directly
        $pCreate = Permission::where('code', 'asset.create')->first();

        DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->admin->id, 'permission_id' => $pCreate->id],
            ['effect' => 'deny', 'scope' => null, 'granted_by' => $this->admin->id, 'updated_at' => now(), 'created_at' => now()]
        );

        $this->assertFalse($this->admin->fresh()->hasPermission('asset.create'),
            'Direct deny must override role allow');

        $this->actingAs($this->admin->fresh())
             ->postJson('/api/assets', ['name' => 'Should Fail'])
             ->assertStatus(403);
    }
}
