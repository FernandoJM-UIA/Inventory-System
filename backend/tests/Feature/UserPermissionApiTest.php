<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\Department;

/**
 * Tests the permission management API endpoints:
 *  GET  /api/users/{id}/permissions
 *  POST /api/users/{id}/permissions
 *  DELETE /api/users/{id}/permissions
 */
class UserPermissionApiTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $target;
    protected $dept;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'API-Test']);

        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'Test',
            'email' => 'admin@api.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->target = User::create([
            'first_name' => 'Target', 'last_name' => 'User',
            'email' => 'target@api.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $adminRole  = Role::firstOrCreate(['name' => 'admin']);
        $pGrant     = Permission::firstOrCreate(['code' => 'user.permission.grant']);
        $pRevoke    = Permission::firstOrCreate(['code' => 'user.permission.revoke']);
        $pViewPerms = Permission::firstOrCreate(['code' => 'user.view.permissions']);

        $adminRole->permissions()->syncWithoutDetaching([$pGrant->id, $pRevoke->id, $pViewPerms->id]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
    }

    // ─── GET permissions ──────────────────────────────────────────────────────

    public function test_admin_can_retrieve_user_permissions(): void
    {
        $response = $this->actingAs($this->admin)
            ->getJson("/api/users/{$this->target->id}/permissions");

        $response->assertStatus(200)
            ->assertJsonStructure(['data' => [
                'role_permissions',
                'direct_permissions',
                'effective_permissions',
            ]]);
    }

    public function test_unauthorized_user_cannot_retrieve_permissions(): void
    {
        // target has no user.view.permissions role
        $this->actingAs($this->target)
            ->getJson("/api/users/{$this->target->id}/permissions")
            ->assertStatus(403);
    }

    // ─── POST grant ───────────────────────────────────────────────────────────

    public function test_admin_can_grant_direct_permission(): void
    {
        Permission::firstOrCreate(['code' => 'asset.create']);

        $response = $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->target->id}/permissions", [
                'permission_code' => 'asset.create',
            ]);

        $response->assertStatus(200);

        // Confirm in effective_permissions
        $effective = $response->json('data.effective_permissions');
        $this->assertContains('asset.create', $effective);

        // Target must now pass hasPermission
        $this->assertTrue($this->target->fresh()->hasPermission('asset.create'));
    }

    public function test_grant_with_invalid_code_returns_422(): void
    {
        $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->target->id}/permissions", [
                'permission_code' => 'nonexistent.permission',
            ])
            ->assertStatus(422);
    }

    // ─── DELETE revoke ────────────────────────────────────────────────────────

    public function test_admin_can_revoke_direct_permission(): void
    {
        $perm = Permission::firstOrCreate(['code' => 'asset.create']);

        // Grant first via API
        $this->actingAs($this->admin)->postJson("/api/users/{$this->target->id}/permissions", [
            'permission_code' => 'asset.create',
        ]);
        $this->assertTrue($this->target->fresh()->hasPermission('asset.create'));

        // Revoke
        $response = $this->actingAs($this->admin)
            ->deleteJson("/api/users/{$this->target->id}/permissions", [
                'permission_code' => 'asset.create',
            ]);

        $response->assertStatus(200);
        $this->assertFalse($this->target->fresh()->hasPermission('asset.create'));
    }

    public function test_unauthorized_user_cannot_grant_permission(): void
    {
        Permission::firstOrCreate(['code' => 'asset.create']);

        $this->actingAs($this->target)
            ->postJson("/api/users/{$this->admin->id}/permissions", [
                'permission_code' => 'asset.create',
            ])
            ->assertStatus(403);
    }
}
