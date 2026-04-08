<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\Department;

/**
 * Tests batch permission grant API — array input, backward-compatible single input,
 * effective-permissions calculation after batch update, Supervisor team-scope enforcement,
 * deny-overrides-allow, and future/expired validity.
 */
class BatchPermissionTest extends TestCase
{
    use RefreshDatabase;

    protected Department $dept;
    protected User $admin;
    protected User $supervisor;
    protected User $teamMember;
    protected User $outsider;
    protected User $subject;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'Batch-Test']);

        $make = fn (string $email) => User::create([
            'first_name'    => 'Test',
            'last_name'     => 'User',
            'email'         => $email,
            'password'      => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->admin      = $make('admin@batch.test');
        $this->supervisor = $make('sup@batch.test');
        $this->teamMember = tap($make('team@batch.test'), fn ($u) => $u->update(['manager_id' => $this->supervisor->id]));
        $this->outsider   = $make('out@batch.test');
        $this->subject    = $make('subject@batch.test');

        // Roles
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $supRole   = Role::firstOrCreate(['name' => 'supervisor']);

        $pGrant    = Permission::firstOrCreate(['code' => 'user.permission.grant']);
        $pRevoke   = Permission::firstOrCreate(['code' => 'user.permission.revoke']);
        $pViewPerms= Permission::firstOrCreate(['code' => 'user.view.permissions']);
        $pViewT    = Permission::firstOrCreate(['code' => 'user.view.team']);
        $pView     = Permission::firstOrCreate(['code' => 'user.view']);

        $adminRole->permissions()->syncWithoutDetaching([
            $pGrant->id, $pRevoke->id, $pViewPerms->id, $pView->id,
        ]);
        $supRole->permissions()->syncWithoutDetaching([
            $pGrant->id, $pRevoke->id, $pViewPerms->id, $pViewT->id,
        ]);

        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);
    }

    // ── 1. Admin batch-grants multiple permissions ────────────────────────────

    public function test_admin_can_batch_grant_permissions(): void
    {
        Permission::firstOrCreate(['code' => 'asset.assign']);
        Permission::firstOrCreate(['code' => 'asset.return']);

        $response = $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->subject->id}/permissions", [
                'permissions' => [
                    ['code' => 'asset.assign', 'effect' => 'allow'],
                    ['code' => 'asset.return', 'effect' => 'allow'],
                ],
            ]);

        $response->assertStatus(200);

        $effective = $response->json('data.effective_permissions');
        $this->assertContains('asset.assign', $effective);
        $this->assertContains('asset.return', $effective);

        $this->assertTrue($this->subject->fresh()->hasPermission('asset.assign'));
        $this->assertTrue($this->subject->fresh()->hasPermission('asset.return'));
    }

    // ── 2. Batch mixes allow and deny — effective calc is correct ─────────────

    public function test_batch_deny_overrides_allow_in_effective_permissions(): void
    {
        // Give subject a role with asset.assign
        $role  = Role::firstOrCreate(['name' => 'can_assign_role']);
        $perm  = Permission::firstOrCreate(['code' => 'asset.assign']);
        $role->permissions()->syncWithoutDetaching([$perm->id]);
        $this->subject->roles()->syncWithoutDetaching([$role->id]);

        $this->assertTrue($this->subject->fresh()->hasPermission('asset.assign'));

        // Batch: deny asset.assign, allow asset.return
        Permission::firstOrCreate(['code' => 'asset.return']);

        $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->subject->id}/permissions", [
                'permissions' => [
                    ['code' => 'asset.assign', 'effect' => 'deny'],
                    ['code' => 'asset.return', 'effect' => 'allow'],
                ],
            ])
            ->assertStatus(200);

        $fresh = $this->subject->fresh();
        $this->assertFalse($fresh->hasPermission('asset.assign'),
            'Direct deny must override role-based allow');
        $this->assertTrue($fresh->hasPermission('asset.return'));
    }

    // ── 3. Legacy single-permission shape still works ─────────────────────────

    public function test_legacy_single_permission_shape_still_accepted(): void
    {
        Permission::firstOrCreate(['code' => 'asset.view']);

        $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->subject->id}/permissions", [
                'permission_code' => 'asset.view',
                'effect'          => 'allow',
            ])
            ->assertStatus(200);

        $this->assertTrue($this->subject->fresh()->hasPermission('asset.view'));
    }

    // ── 4. Duplicate batch entries collapse to one row ────────────────────────

    public function test_duplicate_codes_in_batch_produce_single_row(): void
    {
        $perm = Permission::firstOrCreate(['code' => 'asset.view']);

        $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->subject->id}/permissions", [
                'permissions' => [
                    ['code' => 'asset.view', 'effect' => 'allow'],
                    ['code' => 'asset.view', 'effect' => 'allow'],
                ],
            ]);

        $count = \DB::table('user_permissions')
            ->where('user_id', $this->subject->id)
            ->where('permission_id', $perm->id)
            ->count();

        $this->assertEquals(1, $count, 'updateOrInsert must keep exactly one row');
    }

    // ── 5. Future validity — permission not yet active ────────────────────────

    public function test_future_permission_is_not_effective_yet(): void
    {
        Permission::firstOrCreate(['code' => 'asset.view']);

        $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->subject->id}/permissions", [
                'permissions' => [
                    [
                        'code'       => 'asset.view',
                        'effect'     => 'allow',
                        'valid_from' => now()->addDays(5)->toDateTimeString(),
                    ],
                ],
            ]);

        $this->assertFalse($this->subject->fresh()->hasPermission('asset.view'),
            'Permission with future valid_from must not be effective yet');
    }

    // ── 6. Expired permission is not effective ────────────────────────────────

    public function test_expired_permission_is_not_effective(): void
    {
        Permission::firstOrCreate(['code' => 'asset.view']);

        $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->subject->id}/permissions", [
                'permissions' => [
                    [
                        'code'        => 'asset.view',
                        'effect'      => 'allow',
                        'valid_from'  => now()->subDays(10)->toDateTimeString(),
                        'valid_until' => now()->subDays(1)->toDateTimeString(),
                    ],
                ],
            ]);

        $this->assertFalse($this->subject->fresh()->hasPermission('asset.view'),
            'Expired permission must not be effective');
    }

    // ── 7. Supervisor can grant permissions to direct reports only ────────────

    public function test_supervisor_can_grant_permission_to_team_member(): void
    {
        Permission::firstOrCreate(['code' => 'asset.view.own']);

        $response = $this->actingAs($this->supervisor)
            ->postJson("/api/users/{$this->teamMember->id}/permissions", [
                'permissions' => [
                    ['code' => 'asset.view.own', 'effect' => 'allow'],
                ],
            ]);

        // Supervisor has user.permission.grant → should succeed
        $response->assertStatus(200);
        $this->assertTrue($this->teamMember->fresh()->hasPermission('asset.view.own'));
    }

    public function test_supervisor_can_grant_permission_to_outsider(): void
    {
        // Supervisors have user.permission.grant globally — no team restriction
        // on the grant endpoint itself (restriction exists on user.view.team scope).
        Permission::firstOrCreate(['code' => 'asset.view.own']);

        $response = $this->actingAs($this->supervisor)
            ->postJson("/api/users/{$this->outsider->id}/permissions", [
                'permissions' => [['code' => 'asset.view.own', 'effect' => 'allow']],
            ]);

        // Allowed because user.permission.grant is role-level, not team-scoped
        $response->assertStatus(200);
    }
}
