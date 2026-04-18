<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\Asset;
use App\Models\User;
use App\Models\Permission;
use App\Models\Role;

class FinalPreIntegrationAuditTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->artisan('db:seed', ['--class' => 'PermissionSeeder']);
        $this->artisan('db:seed', ['--class' => 'RoleSeeder']);
        $this->artisan('db:seed', ['--class' => 'RolePermissionSeeder']);
    }

    public function test_put_asset_with_status_returns_422()
    {
        $admin = User::factory()->create();
        $admin->roles()->attach(Role::where('name', 'admin')->first());

        $asset = Asset::factory()->create(['status' => 'available']);

        // Bypass attempt
        $response = $this->actingAs($admin)->putJson("/api/assets/{$asset->id}", [
            'status' => 'assigned',
            'name' => 'Updated Name'
        ]);

        $response->assertStatus(422)
                 ->assertJsonFragment([
                     'message' => 'Status must be updated via /api/assets/{id}/status endpoint.'
                 ]);
    }

    public function test_scope_vs_existence()
    {
        // 1. Existing but unauthorized should be 403
        $employee = User::factory()->create();
        $employee->roles()->attach(Role::where('name', 'employee')->first());

        $unrelatedUser = User::factory()->create();
        $asset = Asset::factory()->create();
        \App\Models\AssetAssignment::create([
            'asset_id' => $asset->id,
            'user_id' => $unrelatedUser->id,
            'assigned_by' => $unrelatedUser->id
        ]);

        $response403 = $this->actingAs($employee)->getJson("/api/assets/{$asset->id}");
        $response403->assertStatus(403);

        // 2. Non-existing should be 404
        $response404 = $this->actingAs($employee)->getJson("/api/assets/00000000-0000-0000-0000-000000000000");
        $response404->assertStatus(404);

        // 3. Setup for Users checks
        $otherUser = User::factory()->create();

        // Check GET /api/users/{id}
        // Employee tries to view unrelated user
        $responseUser403 = $this->actingAs($employee)->getJson("/api/users/{$otherUser->id}");
        $responseUser403->assertStatus(403);

        $responseUser404 = $this->actingAs($employee)->getJson("/api/users/00000000-0000-0000-0000-000000000000");
        $responseUser404->assertStatus(404);
        
        // Check GET /api/users/{id}/assets
        $responseUserAssets403 = $this->actingAs($employee)->getJson("/api/users/{$otherUser->id}/assets");
        $responseUserAssets403->assertStatus(403);
        
        $responseUserAssets404 = $this->actingAs($employee)->getJson("/api/users/00000000-0000-0000-0000-000000000000/assets");
        $responseUserAssets404->assertStatus(404);
        
        // Check GET /api/assets/{id}/assignments
        $responseAssetAssign403 = $this->actingAs($employee)->getJson("/api/assets/{$asset->id}/assignments");
        $responseAssetAssign403->assertStatus(403);
        
        $responseAssetAssign404 = $this->actingAs($employee)->getJson("/api/assets/00000000-0000-0000-0000-000000000000/assignments");
        $responseAssetAssign404->assertStatus(404);
    }

    public function test_soft_delete_user_closes_assignment()
    {
        $admin = User::factory()->create();
        $admin->roles()->attach(Role::where('name', 'admin')->first());

        $employee = User::factory()->create();
        $asset = Asset::factory()->create(['status' => 'available']);

        // Admin assigns asset to employee
        $this->actingAs($admin)->putJson("/api/assets/{$asset->id}/status", [
            'status' => 'assigned',
            'assigned_to' => $employee->id
        ])->assertStatus(200);

        // Verify assignment exists and is active
        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $asset->id,
            'user_id' => $employee->id,
            'returned_at' => null
        ]);

        // Soft delete employee
        $this->actingAs($admin)->deleteJson("/api/users/{$employee->id}")->assertStatus(200);

        // Verify assignment closed
        $this->assertDatabaseMissing('asset_assignments', [
            'asset_id' => $asset->id,
            'user_id' => $employee->id,
            'returned_at' => null
        ]);

        // Verify asset available
        $this->assertEquals('available', $asset->fresh()->status);
    }

    public function test_db_constraint_for_active_assignment()
    {
        $asset = Asset::factory()->create();
        $user1 = User::factory()->create();
        $user2 = User::factory()->create();
        $admin = User::first() ?? User::factory()->create();

        \App\Models\AssetAssignment::create([
            'asset_id' => $asset->id,
            'user_id' => $user1->id,
            'assigned_by' => $user1->id
        ]);

        // Attempting to create another active assignment via API to trigger DB exception mapping
        // We'll mimic an assignment
        $response = $this->actingAs($admin)
             ->putJson("/api/assets/{$asset->id}/status", [
                 'status' => 'assigned',
                 'assigned_to' => $user2->id
             ]);

        // Note: ChangeAssetStatus checks if already assigned, so we bypass it directly via assignment insert
        // but since we want to catch the global handler, let's insert and use a separate route or just manually handle
        // Wait, if we use API, the AssetService throws InvalidArgumentException before hitting DB constraint.
        // Let's create a dummy route or just test the exception handler directly.
        // Actually, creating an assignment via factory or eloquent will throw raw exception because it's not routed.
        // If we want HTTP response, we must make a request. Let's just catch the exception manually in test.
        try {
            \App\Models\AssetAssignment::create([
                'asset_id' => $asset->id,
                'user_id' => $user2->id,
                'assigned_by' => $user2->id
            ]);
            $this->fail('Expected QueryException was not thrown');
        } catch (\Illuminate\Database\QueryException $e) {
            $this->assertStringContainsString('unique constraint', strtolower($e->getMessage()));
        }
    }
}
