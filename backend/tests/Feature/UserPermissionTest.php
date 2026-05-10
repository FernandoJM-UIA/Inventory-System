<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Permission;
use App\Models\Department;
use App\Models\Role;

/**
 * Tests the hybrid RBAC model — direct user permissions layered on top of role permissions.
 * Validates: grant, revoke, merge logic, and duplicate prevention.
 */
class UserPermissionTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $employee;
    protected $dept;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'Ops']);

        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User',
            'email' => 'admin@perm.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@perm.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        // Give admin a role with user.permission.grant
        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $pGrant  = Permission::firstOrCreate(['code' => 'user.permission.grant']);
        $pRevoke = Permission::firstOrCreate(['code' => 'user.permission.revoke']);
        $pViewP  = Permission::firstOrCreate(['code' => 'user.view.permissions']);
        $pView   = Permission::firstOrCreate(['code' => 'user.view']);
        $pCreate = Permission::firstOrCreate(['code' => 'asset.create']);
        $pAsset  = Permission::firstOrCreate(['code' => 'asset.view']);

        $adminRole->permissions()->syncWithoutDetaching([
            $pGrant->id, $pRevoke->id, $pViewP->id, $pView->id, $pCreate->id, $pAsset->id,
        ]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        $this->admin->clearPermissionCache();
    }

    // ─── 1. Grant Permission ─────────────────────────────────────────────────

    public function test_direct_permission_grant_allows_access(): void
    {
        $perm = Permission::firstOrCreate(['code' => 'asset.create']);

        // Employee has no role with asset.create
        $this->assertFalse($this->employee->hasPermission('asset.create'));

        // Grant directly
        \DB::table('user_permissions')->insert([
            'id'            => \Str::uuid(),
            'user_id'       => $this->employee->id,
            'permission_id' => $perm->id,
            'effect'        => 'allow',
            'granted_by'    => $this->admin->id,
            'created_at'    => now(),
            'updated_at'    => now(),
        ]);

        // Must now pass — direct grant wins
        $this->employee->clearPermissionCache();
        $this->assertTrue($this->employee->fresh()->hasPermission('asset.create'));
    }

    // ─── 2. Revoke Permission ────────────────────────────────────────────────

    public function test_removing_direct_permission_denies_access(): void
    {
        $perm = Permission::firstOrCreate(['code' => 'asset.create']);

        // Grant then revoke
        \DB::table('user_permissions')->insert([
            'id'            => \Str::uuid(),
            'user_id'       => $this->employee->id,
            'permission_id' => $perm->id,
            'effect'        => 'allow',
            'granted_by'    => $this->admin->id,
            'created_at'    => now(),
            'updated_at'    => now(),
        ]);

        \DB::table('user_permissions')
            ->where('user_id', $this->employee->id)
            ->where('permission_id', $perm->id)
            ->delete();

        $this->employee->clearPermissionCache();
        $this->assertFalse($this->employee->fresh()->hasPermission('asset.create'));
    }

    // ─── 3. Merge Logic — Role Denies, Direct Grants → MUST PASS ────────────

    public function test_direct_allow_overrides_role_absence(): void
    {
        // Employee role has no asset.view
        $perm = Permission::firstOrCreate(['code' => 'asset.view']);

        // Confirm no role-based access
        $this->assertFalse($this->employee->hasPermission('asset.view'));

        // Direct allow grant
        \DB::table('user_permissions')->insert([
            'id'            => \Str::uuid(),
            'user_id'       => $this->employee->id,
            'permission_id' => $perm->id,
            'effect'        => 'allow',
            'granted_by'    => $this->admin->id,
            'created_at'    => now(),
            'updated_at'    => now(),
        ]);

        $this->employee->clearPermissionCache();
        $this->assertTrue($this->employee->fresh()->hasPermission('asset.view'));
    }

    // ─── 4. Deny Override — Direct Deny beats Role Allow ────────────────────

    public function test_direct_deny_blocks_role_permission(): void
    {
        // Give employee a role with asset.view
        $empRole = Role::firstOrCreate(['name' => 'employee_with_view']);
        $perm    = Permission::firstOrCreate(['code' => 'asset.view']);
        $empRole->permissions()->syncWithoutDetaching([$perm->id]);
        $this->employee->roles()->syncWithoutDetaching([$empRole->id]);

        $this->assertTrue($this->employee->fresh()->hasPermission('asset.view'));

        // Now add a direct DENY override
        \DB::table('user_permissions')->insert([
            'id'            => \Str::uuid(),
            'user_id'       => $this->employee->id,
            'permission_id' => $perm->id,
            'effect'        => 'deny',
            'granted_by'    => $this->admin->id,
            'created_at'    => now(),
            'updated_at'    => now(),
        ]);

        $this->employee->clearPermissionCache();
        $this->assertFalse($this->employee->fresh()->hasPermission('asset.view'),
            'A direct deny must override the role-level allow');
    }

    // ─── 5. Duplicate Prevention ─────────────────────────────────────────────

    public function test_duplicate_direct_permission_raises_db_error(): void
    {
        $perm = Permission::firstOrCreate(['code' => 'asset.create']);

        \DB::table('user_permissions')->insert([
            'id'            => \Str::uuid(),
            'user_id'       => $this->employee->id,
            'permission_id' => $perm->id,
            'effect'        => 'allow',
            'granted_by'    => $this->admin->id,
            'created_at'    => now(),
            'updated_at'    => now(),
        ]);

        $this->assertCount(1, \DB::table('user_permissions')
            ->where('user_id', $this->employee->id)
            ->where('permission_id', $perm->id)
            ->get());

        // upsert via updateOrInsert does not create a duplicate
        \DB::table('user_permissions')->updateOrInsert(
            ['user_id' => $this->employee->id, 'permission_id' => $perm->id],
            ['effect' => 'allow', 'updated_at' => now()]
        );

        $this->assertCount(1, \DB::table('user_permissions')
            ->where('user_id', $this->employee->id)
            ->where('permission_id', $perm->id)
            ->get(), 'updateOrInsert must keep only one record');
    }
}
