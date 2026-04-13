<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\Department;
use App\Models\Asset;
use App\Models\AssetAssignment;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;
use App\Models\Level;
use App\Models\Building;
use Illuminate\Support\Facades\DB;

/**
 * SupervisorScopeTest — validates that a supervisor with only role-level permissions
 * (no explicit user_permissions row) correctly resolves to scope='team'.
 *
 * Critical scenario covered:
 *  - Supervisor with asset.view.team role (no direct user_permissions row)
 *    → can assign to team member (manager_id = supervisor.id)
 *    → cannot assign to external user
 *    → can self-assign (if own-scoped would apply, this must FAIL for team-scope)
 *
 * This tests the EXACT production bug:
 *  Before fix: supervisor without explicit user_permissions.scope → defaults to 'own' → 403
 *  After fix:  supervisor with asset.view.team role → infers scope='team' → 200
 */
class SupervisorScopeTest extends TestCase
{
    use RefreshDatabase;

    protected User       $admin;
    protected User       $supervisor;
    protected User       $teamMember;
    protected User       $externalUser;
    protected Asset      $asset;

    protected function setUp(): void
    {
        parent::setUp();

        $dept = Department::firstOrCreate(['name' => 'ScopeTest-Dept']);
        $bldg = Building::firstOrCreate(['name' => 'ScopeTest-Bldg'], ['department_id' => $dept->id]);
        $lvl  = Level::firstOrCreate(['name' => 'ScopeTest-L1'],      ['building_id'   => $bldg->id]);
        $cat  = Category::firstOrCreate(['name' => 'ScopeTest-Cat']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'ScopeTest-Unit'], ['abbreviation' => 'su']);
        $loc  = Location::firstOrCreate(['name' => 'ScopeTest-Loc'], ['level_id' => $lvl->id]);

        // Users
        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'Scope',
            'email'      => 'admin@superscope.test', 'password' => 'secret',
            'department_id' => $dept->id,
        ]);
        $this->supervisor = User::create([
            'first_name' => 'Sup', 'last_name' => 'Scope',
            'email'      => 'sup@superscope.test', 'password' => 'secret',
            'department_id' => $dept->id,
        ]);
        $this->teamMember = User::create([
            'first_name' => 'Team', 'last_name' => 'Scope',
            'email'      => 'team@superscope.test', 'password' => 'secret',
            'department_id' => $dept->id,
            'manager_id'    => $this->supervisor->id,   // ← direct report
        ]);
        $this->externalUser = User::create([
            'first_name' => 'Ext', 'last_name' => 'Scope',
            'email'      => 'ext@superscope.test', 'password' => 'secret',
            'department_id' => $dept->id,
            // No manager_id — not a direct report of supervisor
        ]);

        // Permissions
        $pChange   = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pView     = Permission::firstOrCreate(['code' => 'asset.view']);
        $pViewTeam = Permission::firstOrCreate(['code' => 'asset.view.team']);

        // ── Admin role: global (asset.view = scope 'all') ────────────────
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $adminRole->permissions()->syncWithoutDetaching([$pChange->id, $pView->id]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        // ── Supervisor role: ROLE PERMISSIONS ONLY — NO user_permissions row ──
        // This is the EXACT production scenario that failed.
        // Supervisor has: asset.change_status + asset.view.team (role-level)
        // NO direct user_permissions row → scope must be inferred as 'team'
        $supRole = Role::firstOrCreate(['name' => 'supervisor']);
        $supRole->permissions()->syncWithoutDetaching([$pChange->id, $pViewTeam->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);
        // *** Deliberately NOT inserting a user_permissions row for supervisor ***

        // Asset
        $this->asset = Asset::create([
            'name'               => 'SupervisorScope Asset',
            'uia_number'         => 'UIA-SUPSCOPE-001',
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Core scope inference tests (no user_permissions row)
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * THE CRITICAL BUG TEST.
     *
     * Supervisor has ONLY role-level asset.view.team.
     * No explicit user_permissions row exists.
     * Scope MUST be inferred as 'team'.
     * Assigning to a direct report MUST succeed (200).
     */
    public function test_supervisor_with_role_only_can_assign_to_team_member(): void
    {
        // Verify there is NO direct user_permissions row (production-accurate scenario)
        $pChange = Permission::where('code', 'asset.change_status')->first();
        $directRow = DB::table('user_permissions')
            ->where('user_id', $this->supervisor->id)
            ->where('permission_id', $pChange->id)
            ->first();
        $this->assertNull($directRow, 'This test requires NO user_permissions row to reproduce the bug');

        $response = $this->actingAs($this->supervisor)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->teamMember->id,
            ]);

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.status', 'assigned');

        $this->assertDatabaseHas('asset_assignments', [
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->teamMember->id,
            'assigned_by' => $this->supervisor->id,
        ]);
    }

    /**
     * Supervisor with role-only scope CANNOT assign to external users.
     */
    public function test_supervisor_with_role_only_cannot_assign_to_external_user(): void
    {
        $response = $this->actingAs($this->supervisor)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->externalUser->id,
            ]);

        $response->assertStatus(403);

        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id' => $this->asset->id,
            'user_id'  => $this->externalUser->id,
        ]);
    }

    /**
     * Supervisor with team scope CANNOT self-assign (self is not a direct report).
     */
    public function test_supervisor_with_role_only_cannot_self_assign(): void
    {
        $response = $this->actingAs($this->supervisor)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->supervisor->id,
            ]);

        // supervisor.manager_id is not supervisor.id → 403
        $response->assertStatus(403);
    }

    /**
     * Supervisor can change status to non-assigned states (no assignee scope check).
     */
    public function test_supervisor_with_role_only_can_change_status_to_maintenance(): void
    {
        $response = $this->actingAs($this->supervisor)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status' => 'maintenance',
            ]);

        $response->assertStatus(200)
                 ->assertJsonPath('data.status', 'maintenance');
    }

    /**
     * Admin with explicit user_permissions row scope='own' still uses the explicit row
     * (direct-permission row takes priority over role-inferred scope).
     */
    public function test_direct_permission_scope_overrides_role_inferred_scope(): void
    {
        // Grant admin explicit scope='own' via direct user_permissions row
        $pChange = Permission::where('code', 'asset.change_status')->first();
        DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->admin->id, 'permission_id' => $pChange->id],
            ['effect' => 'allow', 'scope' => 'own', 'granted_by' => $this->admin->id, 'updated_at' => now(), 'created_at' => now()]
        );

        // Admin has asset.view (would infer 'all') BUT explicit scope='own' takes priority
        // Assigning to teamMember should fail because asset.view.own means self-assign only
        $response = $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->teamMember->id,
            ]);

        // 'own' scope means admin can only self-assign — teamMember is not admin
        $response->assertStatus(403);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Mixed scope scenarios
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Admin (asset.view role) correctly gets scope='all' without any user_permissions row.
     */
    public function test_admin_without_direct_row_gets_all_scope(): void
    {
        // No user_permissions row for admin — verify scope is still 'all'
        $response = $this->actingAs($this->admin)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->externalUser->id,  // external — only reachable with scope=all
            ]);

        $response->assertStatus(200);
    }

    /**
     * Supervisor can view own asset (assigned to them to confirm ownership).
     * This validates the index scoping works consistently with status-change scoping.
     */
    public function test_supervisor_can_view_team_assets_after_assignment(): void
    {
        // Assign via admin
        AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->teamMember->id,
            'assigned_by' => $this->admin->id,
        ]);

        // Supervisor should see the asset (assigned to team member)
        $resp = $this->actingAs($this->supervisor)
            ->getJson('/api/assets')
            ->assertStatus(200);

        $assetIds = collect($resp->json('data.data'))->pluck('id')->toArray();
        $this->assertContains($this->asset->id, $assetIds,
            'Supervisor must see assets assigned to their team members');
    }

    /**
     * Supervisor cannot see assets assigned to external users.
     */
    public function test_supervisor_cannot_view_external_user_assets(): void
    {
        AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $this->externalUser->id,   // not in team
            'assigned_by' => $this->admin->id,
        ]);

        $resp = $this->actingAs($this->supervisor)
            ->getJson('/api/assets')
            ->assertStatus(200);

        $assetIds = collect($resp->json('data.data'))->pluck('id')->toArray();
        $this->assertNotContains($this->asset->id, $assetIds,
            'Supervisor must NOT see assets assigned to external users');
    }
}
