<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Role;
use App\Models\Permission;

/**
 * Tests RBAC enforcement on UserController:
 *  - Admin: full global update
 *  - Supervisor: team-only update (Option A STRICT)
 *  - Employee / Auditor: forbidden
 *  - View scoping per role
 */
class UserRBACScopeTest extends TestCase
{
    use RefreshDatabase;

    protected $dept;
    protected $admin;
    protected $supervisor;
    protected $teamMember;      // manager_id = supervisor
    protected $externalUser;    // manager_id = null (different team)
    protected $employee;
    protected $auditor;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept  = Department::firstOrCreate(['name' => 'Engineering']);
        $bldg        = Building::firstOrCreate(['name' => 'Main'], ['department_id' => $this->dept->id]);
        $lvl         = Level::firstOrCreate(['name' => 'G'],        ['building_id'  => $bldg->id]);

        // ── Users ──────────────────────────────────────────────────────────
        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User',
            'email' => 'admin@rbac.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->supervisor = User::create([
            'first_name' => 'Sup', 'last_name' => 'User',
            'email' => 'sup@rbac.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->teamMember = User::create([
            'first_name' => 'Team', 'last_name' => 'Member',
            'email' => 'team@rbac.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
            'manager_id' => $this->supervisor->id,
        ]);

        $this->externalUser = User::create([
            'first_name' => 'Ext', 'last_name' => 'User',
            'email' => 'ext@rbac.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
            // no manager_id → belongs to no supervisor
        ]);

        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@rbac.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->auditor = User::create([
            'first_name' => 'Aud', 'last_name' => 'User',
            'email' => 'aud@rbac.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        // ── Roles & Permissions ────────────────────────────────────────────
        $adminRole    = Role::firstOrCreate(['name' => 'admin']);
        $supRole      = Role::firstOrCreate(['name' => 'supervisor']);
        $empRole      = Role::firstOrCreate(['name' => 'employee']);
        $audRole      = Role::firstOrCreate(['name' => 'auditor']);

        $pUserView       = Permission::firstOrCreate(['code' => 'user.view']);
        $pUserCreate     = Permission::firstOrCreate(['code' => 'user.create']);
        $pUserUpdate     = Permission::firstOrCreate(['code' => 'user.update']);
        $pUserDelete     = Permission::firstOrCreate(['code' => 'user.delete']);
        $pUserViewTeam   = Permission::firstOrCreate(['code' => 'user.view.team']);
        $pUserUpdateTeam = Permission::firstOrCreate(['code' => 'user.update.team']);

        // Admin gets all user permissions
        $adminRole->permissions()->syncWithoutDetaching([
            $pUserView->id, $pUserCreate->id, $pUserUpdate->id, $pUserDelete->id,
        ]);

        // Supervisor: STRICT option A — team only
        $supRole->permissions()->syncWithoutDetaching([
            $pUserViewTeam->id, $pUserUpdateTeam->id,
        ]);

        // Employee & Auditor: no user permissions
        // (auditor gets user.view per seeder, but in isolation tests we keep it empty)

        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);
        $this->employee->roles()->syncWithoutDetaching([$empRole->id]);
        $this->auditor->roles()->syncWithoutDetaching([$audRole->id]);
    }

    // ── VIEW SCOPING ───────────────────────────────────────────────────────

    /** Admin sees all users */
    public function test_admin_sees_all_users(): void
    {
        $response = $this->actingAs($this->admin)->getJson('/api/users');

        $response->assertStatus(200);
        $ids = collect($response->json('data.data'))->pluck('id');
        $this->assertTrue($ids->contains($this->externalUser->id));
        $this->assertTrue($ids->contains($this->teamMember->id));
    }

    /** Supervisor only sees team members + self */
    public function test_supervisor_sees_only_team_users(): void
    {
        $response = $this->actingAs($this->supervisor)->getJson('/api/users');

        $response->assertStatus(200);
        $ids = collect($response->json('data.data'))->pluck('id');

        $this->assertTrue($ids->contains($this->teamMember->id),   'Team member should be visible');
        $this->assertTrue($ids->contains($this->supervisor->id),    'Self should be visible');
        $this->assertFalse($ids->contains($this->externalUser->id), 'External user must NOT be visible');
    }

    /** Supervisor cannot view an external user directly */
    public function test_supervisor_cannot_show_external_user(): void
    {
        $this->actingAs($this->supervisor)
            ->getJson("/api/users/{$this->externalUser->id}")
            ->assertStatus(403);
    }

    /** Supervisor can view their own team member */
    public function test_supervisor_can_show_team_member(): void
    {
        $this->actingAs($this->supervisor)
            ->getJson("/api/users/{$this->teamMember->id}")
            ->assertStatus(200)
            ->assertJsonPath('data.id', $this->teamMember->id);
    }

    // ── UPDATE ─────────────────────────────────────────────────────────────

    /** Admin updates any user → 200 */
    public function test_admin_can_update_any_user(): void
    {
        $this->actingAs($this->admin)
            ->putJson("/api/users/{$this->externalUser->id}", [
                'first_name' => 'Updated',
                'last_name'  => 'ByAdmin',
                'email'      => $this->externalUser->email,
                'department_id' => $this->dept->id,
            ])
            ->assertStatus(200)
            ->assertJsonPath('data.first_name', 'Updated');
    }

    /** Supervisor updates their team member → 200 */
    public function test_supervisor_can_update_team_member(): void
    {
        $this->actingAs($this->supervisor)
            ->putJson("/api/users/{$this->teamMember->id}", [
                'first_name' => 'TeamUpdated',
                'last_name'  => 'Member',
                'email'      => $this->teamMember->email,
                'department_id' => $this->dept->id,
            ])
            ->assertStatus(200)
            ->assertJsonPath('data.first_name', 'TeamUpdated');
    }

    /** Supervisor updates external user → 403 */
    public function test_supervisor_cannot_update_external_user(): void
    {
        $this->actingAs($this->supervisor)
            ->putJson("/api/users/{$this->externalUser->id}", [
                'first_name' => 'Hacked',
                'last_name'  => 'Attempt',
                'email'      => $this->externalUser->email,
                'department_id' => $this->dept->id,
            ])
            ->assertStatus(403);
    }

    /** Employee cannot update any user → 403 */
    public function test_employee_cannot_update_user(): void
    {
        $this->actingAs($this->employee)
            ->putJson("/api/users/{$this->externalUser->id}", [
                'first_name' => 'EmpHack', 'last_name' => 'X',
                'email' => $this->externalUser->email,
                'department_id' => $this->dept->id,
            ])
            ->assertStatus(403);
    }

    /** Auditor cannot update any user → 403 */
    public function test_auditor_cannot_update_user(): void
    {
        $this->actingAs($this->auditor)
            ->putJson("/api/users/{$this->externalUser->id}", [
                'first_name' => 'AudHack', 'last_name' => 'X',
                'email' => $this->externalUser->email,
                'department_id' => $this->dept->id,
            ])
            ->assertStatus(403);
    }

    // ── DELETE ─────────────────────────────────────────────────────────────

    /** Admin can delete a user */
    public function test_admin_can_delete_user(): void
    {
        $this->actingAs($this->admin)
            ->deleteJson("/api/users/{$this->externalUser->id}")
            ->assertStatus(200);

        $this->assertSoftDeleted('users', ['id' => $this->externalUser->id]);
    }

    /** Employee cannot delete */
    public function test_employee_cannot_delete_user(): void
    {
        $this->actingAs($this->employee)
            ->deleteJson("/api/users/{$this->externalUser->id}")
            ->assertStatus(403);
    }
}
