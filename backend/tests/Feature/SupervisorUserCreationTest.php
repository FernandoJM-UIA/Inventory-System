<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\Department;

/**
 * Tests Supervisor-enforced user creation rules:
 *  - manager_id auto-assigned
 *  - incoming manager_id ignored
 *  - cannot create Admin or Supervisor
 */
class SupervisorUserCreationTest extends TestCase
{
    use RefreshDatabase;

    protected $supervisor;
    protected $dept;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'Field']);

        $this->supervisor = User::create([
            'first_name' => 'Sup', 'last_name' => 'User',
            'email'      => 'sup@create.test',
            'password'   => 'secret',
            'department_id' => $this->dept->id,
        ]);

        // Supervisor: user.create only (not user.update = global)
        $supRole = Role::firstOrCreate(['name' => 'supervisor']);
        $pCreate = Permission::firstOrCreate(['code' => 'user.create']);
        $pViewT  = Permission::firstOrCreate(['code' => 'user.view.team']);
        $pUpdT   = Permission::firstOrCreate(['code' => 'user.update.team']);

        $supRole->permissions()->syncWithoutDetaching([$pCreate->id, $pViewT->id, $pUpdT->id]);
        $this->supervisor->roles()->syncWithoutDetaching([$supRole->id]);
    }

    // ─── 1. Creates employee — manager_id auto set ───────────────────────────

    public function test_supervisor_creates_employee_with_auto_manager_id(): void
    {
        $response = $this->actingAs($this->supervisor)
            ->postJson('/api/users', [
                'first_name'    => 'New',
                'last_name'     => 'Employee',
                'email'         => 'newemployee@test.com',
                'password'      => 'securepass',
                'department_id' => $this->dept->id,
            ]);

        $response->assertStatus(201);

        $this->assertDatabaseHas('users', [
            'email'      => 'newemployee@test.com',
            'manager_id' => $this->supervisor->id,
        ]);
    }

    // ─── 2. Incoming manager_id is ignored ───────────────────────────────────

    public function test_supervisor_cannot_override_manager_id(): void
    {
        // Create a different manager to try to spoof
        $otherManager = User::create([
            'first_name'    => 'Other', 'last_name' => 'Manager',
            'email'         => 'other@mgr.test',
            'password'      => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $response = $this->actingAs($this->supervisor)
            ->postJson('/api/users', [
                'first_name'    => 'Emp',
                'last_name'     => 'WithFakeManager',
                'email'         => 'fakemanager@test.com',
                'password'      => 'securepass',
                'department_id' => $this->dept->id,
                'manager_id'    => $otherManager->id,  // Should be ignored
            ]);

        $response->assertStatus(201);

        // manager_id must be forced to supervisor, not otherManager
        $this->assertDatabaseHas('users', [
            'email'      => 'fakemanager@test.com',
            'manager_id' => $this->supervisor->id,
        ]);
        $this->assertDatabaseMissing('users', [
            'email'      => 'fakemanager@test.com',
            'manager_id' => $otherManager->id,
        ]);
    }

    // ─── 3. Cannot create an admin ───────────────────────────────────────────

    public function test_supervisor_cannot_create_admin_role(): void
    {
        $response = $this->actingAs($this->supervisor)
            ->postJson('/api/users', [
                'first_name'    => 'Bad',
                'last_name'     => 'Actor',
                'email'         => 'badactor@test.com',
                'password'      => 'securepass',
                'department_id' => $this->dept->id,
                'role'          => 'admin',   // Restricted field
            ]);

        $response->assertStatus(403);
        $this->assertDatabaseMissing('users', ['email' => 'badactor@test.com']);
    }

    // ─── 4. Cannot create a supervisor ───────────────────────────────────────

    public function test_supervisor_cannot_create_supervisor_role(): void
    {
        $response = $this->actingAs($this->supervisor)
            ->postJson('/api/users', [
                'first_name'    => 'Another',
                'last_name'     => 'Supervisor',
                'email'         => 'anothersup@test.com',
                'password'      => 'securepass',
                'department_id' => $this->dept->id,
                'role'          => 'supervisor',
            ]);

        $response->assertStatus(403);
        $this->assertDatabaseMissing('users', ['email' => 'anothersup@test.com']);
    }
}
