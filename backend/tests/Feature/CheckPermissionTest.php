<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\WithFaker;
use Tests\TestCase;

class CheckPermissionTest extends TestCase
{
    use RefreshDatabase;

    protected bool $seed = true; // Use the unified DatabaseSeeder

    public function test_unauthenticated_user_cannot_access_protected_route(): void
    {
        $response = $this->getJson('/api/user');
        $response->assertStatus(401);
    }

    public function test_user_without_permission_is_forbidden(): void
    {
        // An employee should NOT have asset.create permission
        $employee = \App\Models\User::where('email', 'employee@university.edu')->first();
        if (!$employee) {
            $this->markTestSkipped('Seeded employee user not found.');
        }

        $response = $this->actingAs($employee, 'sanctum')->postJson('/api/assets', [
            'name' => 'Should Fail',
        ]);

        $response->assertStatus(403)
                 ->assertJsonPath('success', false)
                 ->assertJsonPath('message', 'Forbidden');
    }

    public function test_user_with_permission_can_access(): void
    {
        // Admin has ALL permissions mapped
        $admin = \App\Models\User::where('email', 'admin@university.edu')->first();
        if (!$admin) {
            $this->markTestSkipped('Seeded admin user not found.');
        }

        $response = $this->actingAs($admin, 'sanctum')->postJson('/api/assets', [
            'name' => 'Should Pass auth',
        ]);

        // Since AssetController@store is likely throwing a validation error or 201 created, we assert we bypass 403.
        $this->assertNotEquals(403, $response->getStatusCode());
    }
}
