<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Department;
use App\Models\Role;
use App\Models\Permission;

class UserWorkflowTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $employee;
    protected $dept;

    protected function setUp(): void
    {
        parent::setUp();
        
        $this->dept = Department::firstOrCreate(['name' => 'HR']);
        
        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User',
            'email' => 'admin@test.com', 'password' => 'password',
            'department_id' => $this->dept->id
        ]);

        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@test.com', 'password' => 'password',
            'department_id' => $this->dept->id
        ]);

        $adminRole = Role::firstOrCreate(['name' => 'admin']);
        $pCreate = Permission::firstOrCreate(['code' => 'user.create']);
        $adminRole->permissions()->syncWithoutDetaching([$pCreate->id]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);
    }

    public function test_admin_create_user()
    {
        $payload = [
            'first_name' => 'New',
            'last_name' => 'Hire',
            'email' => 'newhire@test.com',
            'password' => 'securepass',
            'department_id' => $this->dept->id
        ];

        $this->actingAs($this->admin)
            ->postJson('/api/users', $payload)
            ->assertStatus(201)
            ->assertJsonPath('data.email', 'newhire@test.com');
            
        $this->assertDatabaseHas('users', ['email' => 'newhire@test.com']);
    }

    public function test_user_validation_errors()
    {
        $payload = [
            'first_name' => 'New',
            'email' => 'invalid-email',
            // Missing password, last_name, department_id
        ];

        $this->actingAs($this->admin)
            ->postJson('/api/users', $payload)
            ->assertStatus(422)
            ->assertJsonValidationErrors(['last_name', 'email', 'password', 'department_id']);
    }

    public function test_rbac_user_restriction()
    {
        $payload = [
            'first_name' => 'Hack',
            'last_name' => 'Try',
            'email' => 'hack@test.com',
            'password' => 'securepass',
            'department_id' => $this->dept->id
        ];

        // Employee lacks 'user.create'
        $this->actingAs($this->employee)
            ->postJson('/api/users', $payload)
            ->assertStatus(403);
    }
}
