<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Department;
use Illuminate\Support\Facades\Hash;

class ApiConsistencyTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->artisan('db:seed', ['--class' => 'PermissionSeeder']);
        $this->artisan('db:seed', ['--class' => 'RoleSeeder']);
        $this->artisan('db:seed', ['--class' => 'RolePermissionSeeder']);
        
        $this->department = Department::factory()->create(['name' => 'General']);
    }

    /** @test */
    public function unauthenticated_requests_to_auth_routes_return_401()
    {
        // New routes with /auth/ prefix
        $this->getJson('/api/auth/me')->assertStatus(401);
        $this->postJson('/api/auth/logout')->assertStatus(401);
    }

    /** @test */
    public function authenticated_request_to_me_returns_200()
    {
        $user = User::factory()->create();
        $this->actingAs($user, 'sanctum')->getJson('/api/auth/me')->assertStatus(200);
    }

    /** @test */
    public function assignment_endpoint_returns_404_for_non_existent_user()
    {
        $admin = User::factory()->create();
        $admin->roles()->attach(Role::where('name', 'admin')->first()->id);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/users/00000000-0000-0000-0000-000000000000/assignments')
            ->assertStatus(404)
            ->assertJson(['success' => false, 'message' => 'Record not found.']);
    }

    /** @test */
    public function assignment_endpoint_returns_403_for_unauthorized_access()
    {
        $employee1 = User::factory()->create();
        $employee1->roles()->attach(Role::where('name', 'employee')->first()->id);
        
        $employee2 = User::factory()->create();
        $employee2->roles()->attach(Role::where('name', 'employee')->first()->id);

        // Employee 1 tries to access Employee 2's assignments
        $this->actingAs($employee1, 'sanctum')
            ->getJson("/api/users/{$employee2->id}/assignments")
            ->assertStatus(403);
    }

    /** @test */
    public function assignment_endpoint_returns_200_empty_array_when_no_assignments()
    {
        $employee = User::factory()->create();
        $employee->roles()->attach(Role::where('name', 'employee')->first()->id);

        $response = $this->actingAs($employee, 'sanctum')
            ->getJson("/api/users/{$employee->id}/assignments")
            ->assertStatus(200);

        // Paginated structure: data should contain an array, and it should be empty
        $response->assertJsonStructure(['data' => ['data']]);
        $this->assertEmpty($response->json('data.data'));
    }

    /** @test */
    public function user_creation_assigns_default_employee_role()
    {
        $admin = User::factory()->create();
        $admin->roles()->attach(Role::where('name', 'admin')->first()->id);

        $userData = [
            'first_name' => 'John',
            'last_name' => 'Doe',
            'email' => 'john@example.com',
            'password' => 'password123',
            'department_id' => $this->department->id,
            'is_active' => true,
        ];

        $response = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/users', $userData)
            ->assertStatus(201);

        $userId = $response->json('data.id');
        $user = User::find($userId);

        $this->assertTrue($user->roles()->where('name', 'employee')->exists());
    }

    /** @test */
    public function user_creation_respects_explicit_role()
    {
        $admin = User::factory()->create();
        $admin->roles()->attach(Role::where('name', 'admin')->first()->id);

        $userData = [
            'first_name' => 'Supervisor',
            'last_name' => 'User',
            'email' => 'sup@example.com',
            'password' => 'password123',
            'department_id' => $this->department->id,
            'role' => 'supervisor',
            'is_active' => true,
        ];

        $response = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/users', $userData)
            ->assertStatus(201);

        $userId = $response->json('data.id');
        $user = User::find($userId);

        $this->assertTrue($user->roles()->where('name', 'supervisor')->exists());
        $this->assertFalse($user->roles()->where('name', 'employee')->exists());
    }
}
