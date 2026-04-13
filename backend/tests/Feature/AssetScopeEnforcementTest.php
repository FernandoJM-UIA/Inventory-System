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
 * Covers all scope enforcement rules for PUT /api/assets/{id}/status,
 * batch permission assignment with scope+allowed_statuses,
 * and full lifecycle security tests.
 *
 * Scope matrix:
 *   'own'  → actor must be the assigned user of the asset
 *   'team' → actor must be manager of the assigned user
 *   'all'  → unrestricted
 *   null   → defaults to 'own' (or 'all' for admin-class users with asset.view)
 */
class AssetScopeEnforcementTest extends TestCase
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

        $this->dept = Department::firstOrCreate(['name' => 'Scope-Test']);
        $bldg = Building::firstOrCreate(['name' => 'Scope-Block'], ['department_id' => $this->dept->id]);
        $lvl  = Level::firstOrCreate(['name' => 'Scope-L1'],      ['building_id'   => $bldg->id]);

        $this->admin      = User::create([
            'first_name' => 'Admin', 'last_name' => 'Scope',
            'email' => 'admin@scope.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);
        $this->supervisor = User::create([
            'first_name' => 'Sup', 'last_name' => 'Scope',
            'email' => 'sup@scope.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);
        $this->teamMember = User::create([
            'first_name' => 'Team', 'last_name' => 'Scope',
            'email' => 'team@scope.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
            'manager_id'    => $this->supervisor->id,
        ]);
        $this->outsider = User::create([
            'first_name' => 'Out', 'last_name' => 'Scope',
            'email' => 'out@scope.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        // Permissions
        $pChange    = Permission::firstOrCreate(['code' => 'asset.change_status']);
        $pView      = Permission::firstOrCreate(['code' => 'asset.view']);
        $pGrant     = Permission::firstOrCreate(['code' => 'user.permission.grant']);
        $pRevokeP   = Permission::firstOrCreate(['code' => 'user.permission.revoke']);
        $pViewPerms = Permission::firstOrCreate(['code' => 'user.view.permissions']);

        // Admin role: all permissions (scope=all via asset.view)
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $adminRole->permissions()->syncWithoutDetaching([
            $pChange->id, $pView->id, $pGrant->id, $pRevokeP->id, $pViewPerms->id,
        ]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        // Supervisor: change_status (scope=team via direct permission)
        $supRole = Role::firstOrCreate(['name' => 'supervisor']);
        $supRole->permissions()->syncWithoutDetaching([$pChange->id, $pGrant->id, $pViewPerms->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);

        // Grant supervisor scope=team directly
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
        $cat  = Category::firstOrCreate(['name' => 'Scope-Cat']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'Scope-Unit'], ['abbreviation' => 'scu']);
        $loc  = Location::firstOrCreate(['name' => 'Scope-Room'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name'               => 'Scope Asset',
            'uia_number'         => 'UIA-SCOPE-001',
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
    }

    private function putStatus(User $actor, string $status): \Illuminate\Testing\TestResponse
    {
        return $this->actingAs($actor)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => $status]);
    }

    private function assignAssetTo(User $user): AssetAssignment
    {
        // Put asset in assigned state with a real assignment row
        $this->asset->status = 'assigned';
        $this->asset->save();

        return AssetAssignment::create([
            'asset_id'    => $this->asset->id,
            'user_id'     => $user->id,
            'assigned_by' => $this->admin->id,
        ]);
    }

    // ── Scope: 'all' ─────────────────────────────────────────────────────

    public function test_admin_scope_all_can_change_any_asset(): void
    {
        // Asset is unassigned — admin should still succeed with scope=all
        $this->putStatus($this->admin, 'maintenance')->assertStatus(200);
    }

    public function test_admin_can_change_asset_assigned_to_anyone(): void
    {
        $this->assignAssetTo($this->outsider);
        $this->putStatus($this->admin, 'available')->assertStatus(200);
    }

    // ── Scope: 'team' ─────────────────────────────────────────────────────

    public function test_supervisor_team_scope_can_change_team_member_asset(): void
    {
        $this->assignAssetTo($this->teamMember);
        $this->putStatus($this->supervisor, 'available')->assertStatus(200);
    }

    public function test_supervisor_team_scope_cannot_change_outsider_asset(): void
    {
        // Outsider has no manager_id = supervisor, so it's outside scope
        $this->assignAssetTo($this->outsider);
        $this->putStatus($this->supervisor, 'available')->assertStatus(403);
    }

    public function test_supervisor_team_scope_can_change_unassigned_asset(): void
    {
        // Unassigned assets → no assignment record → reachable by team scope
        $this->putStatus($this->supervisor, 'maintenance')->assertStatus(200);
    }

    // ── Scope: 'own' ──────────────────────────────────────────────────────

    public function test_own_scope_user_can_change_own_asset(): void
    {
        $pChange = Permission::firstOrCreate(['code' => 'asset.change_status']);

        // Grant teamMember scope=own
        \DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->teamMember->id, 'permission_id' => $pChange->id],
            [
                'effect'     => 'allow',
                'scope'      => 'own',
                'granted_by' => $this->admin->id,
                'updated_at' => now(),
                'created_at' => now(),
            ]
        );

        $this->assignAssetTo($this->teamMember);

        // teamMember owns this asset → should succeed
        $this->actingAs($this->teamMember)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'available'])
            ->assertStatus(200);
    }

    public function test_own_scope_user_cannot_change_others_asset(): void
    {
        $pChange = Permission::firstOrCreate(['code' => 'asset.change_status']);

        // Grant teamMember scope=own
        \DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->teamMember->id, 'permission_id' => $pChange->id],
            [
                'effect'     => 'allow',
                'scope'      => 'own',
                'granted_by' => $this->admin->id,
                'updated_at' => now(),
                'created_at' => now(),
            ]
        );

        // Asset is assigned to outsider, not to teamMember
        $this->assignAssetTo($this->outsider);

        $this->actingAs($this->teamMember)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'available'])
            ->assertStatus(403);
    }

    // ── allowed_statuses restriction ──────────────────────────────────────

    public function test_allowed_statuses_restricts_valid_transitions(): void
    {
        $pChange = Permission::firstOrCreate(['code' => 'asset.change_status']);

        // Grant teamMember scope=all BUT only allow [assigned, available]
        \DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->teamMember->id, 'permission_id' => $pChange->id],
            [
                'effect'           => 'allow',
                'scope'            => 'all',
                'allowed_statuses' => json_encode(['assigned', 'available']),
                'granted_by'       => $this->admin->id,
                'updated_at'       => now(),
                'created_at'       => now(),
            ]
        );

        // Should FAIL — 'maintenance' not in allowed list
        $this->actingAs($this->teamMember)
            ->putJson("/api/assets/{$this->asset->id}/status", ['status' => 'maintenance'])
            ->assertStatus(422)
            ->assertJsonPath('success', false);

        // Should SUCCEED — 'assigned' is in allowed list
        $this->actingAs($this->teamMember)
            ->putJson("/api/assets/{$this->asset->id}/status", [
                'status'      => 'assigned',
                'assigned_to' => $this->outsider->id,
            ])
            ->assertStatus(200);
    }

    // ── Batch permission with scope + allowed_statuses ────────────────────

    public function test_batch_grant_with_scope_and_allowed_statuses(): void
    {
        Permission::firstOrCreate(['code' => 'asset.change_status']);

        $response = $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->teamMember->id}/permissions", [
                'permissions' => [
                    [
                        'code'             => 'asset.change_status',
                        'effect'           => 'allow',
                        'scope'            => 'own',
                        'allowed_statuses' => ['assigned', 'available'],
                    ],
                ],
            ]);

        $response->assertStatus(200);

        // Verify persisted in DB
        $row = \DB::table('user_permissions')
            ->join('permissions', 'permissions.id', '=', 'user_permissions.permission_id')
            ->where('user_permissions.user_id', $this->teamMember->id)
            ->where('permissions.code', 'asset.change_status')
            ->first();

        $this->assertEquals('own', $row->scope);
        $this->assertEquals(json_encode(['assigned', 'available']), $row->allowed_statuses);
    }

    // ── Security — no permission ──────────────────────────────────────────

    public function test_user_without_change_status_permission_gets_403(): void
    {
        $this->putStatus($this->outsider, 'maintenance')->assertStatus(403);
    }

    // ── Deny overrides allow ──────────────────────────────────────────────

    public function test_deny_override_blocks_change_status(): void
    {
        $pChange = Permission::firstOrCreate(['code' => 'asset.change_status']);

        // Give teamMember role with asset.change_status
        $tempRole = Role::firstOrCreate(['name' => 'temp_changer']);
        $tempRole->permissions()->syncWithoutDetaching([$pChange->id]);
        $this->teamMember->roles()->syncWithoutDetaching([$tempRole->id]);

        $this->assertTrue($this->teamMember->fresh()->hasPermission('asset.change_status'));

        // Direct deny override
        \DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->teamMember->id, 'permission_id' => $pChange->id],
            [
                'effect'     => 'deny',
                'scope'      => null,
                'granted_by' => $this->admin->id,
                'updated_at' => now(),
                'created_at' => now(),
            ]
        );

        $this->assertFalse($this->teamMember->fresh()->hasPermission('asset.change_status'),
            'Direct deny must block role-level allow');

        $this->putStatus($this->teamMember, 'maintenance')->assertStatus(403);
    }

    // ── Full lifecycle with history verification ───────────────────────────

    public function test_full_lifecycle_status_changes_and_history(): void
    {
        $pHistory = Permission::firstOrCreate(['code' => 'asset.history.view']);
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $adminRole->permissions()->syncWithoutDetaching([$pHistory->id]);

        // available → maintenance
        $this->putStatus($this->admin, 'maintenance')->assertStatus(200);

        // maintenance → lost
        $this->putStatus($this->admin, 'lost')->assertStatus(200);

        // lost → available
        $this->putStatus($this->admin, 'available')->assertStatus(200);

        // Verify history log
        $histResp = $this->actingAs($this->admin)
            ->getJson("/api/assets/{$this->asset->id}/history");

        $histResp->assertStatus(200);
        $actions = collect($histResp->json('data'))->pluck('action')->toArray();
        $this->assertCount(3, array_filter($actions, fn ($a) => $a === 'status_changed'));

        $this->assertDatabaseHas('assets', ['id' => $this->asset->id, 'status' => 'available']);
    }
}
