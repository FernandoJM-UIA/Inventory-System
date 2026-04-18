<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\Department;
use Illuminate\Support\Facades\DB;

class AuthContractTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        // Create basic department
        Department::firstOrCreate(['id' => \Illuminate\Support\Str::uuid(), 'name' => 'IT']);
    }

    public function test_login_response_structure_is_unified_with_user_resource()
    {
        $user = User::factory()->create([
            'email' => 'test@example.com',
            'password' => 'password123',
        ]);

        $response = $this->postJson('/api/login', [
            'email' => 'test@example.com',
            'password' => 'password123',
        ]);

        $response->assertStatus(200)
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'token',
                    'user' => [
                        'id',
                        'first_name',
                        'last_name',
                        'full_name',
                        'email',
                        'effective_permissions'
                    ]
                ]
            ]);
        
        $this->assertNotNull($response->json('data.user.full_name'));
        $this->assertIsArray($response->json('data.user.effective_permissions'));
    }

    public function test_auth_me_includes_effective_permissions()
    {
        $user = User::factory()->create();
        
        $response = $this->actingAs($user, 'sanctum')->getJson('/api/auth/me');

        $response->assertStatus(200)
            ->assertJsonStructure([
                'success',
                'data' => [
                    'id',
                    'effective_permissions'
                ]
            ]);
        
        $this->assertIsArray($response->json('data.effective_permissions'));
    }

    public function test_permission_logic_denies_override_allows()
    {
        $user = User::factory()->create();
        
        // 1. Create permissions
        $perm1 = Permission::create(['id' => \Illuminate\Support\Str::uuid(), 'code' => 'asset.view', 'description' => 'View assets']);
        $perm2 = Permission::create(['id' => \Illuminate\Support\Str::uuid(), 'code' => 'asset.create', 'description' => 'Create assets']);
        
        // 2. Assign Role with perm1
        $role = Role::create(['id' => \Illuminate\Support\Str::uuid(), 'name' => 'test-role']);
        $role->permissions()->attach($perm1->id);
        $user->roles()->attach($role->id);
        
        // 3. Add direct ALLOW for perm2
        DB::table('user_permissions')->insert([
            'user_id' => $user->id,
            'permission_id' => $perm2->id,
            'effect' => 'allow',
            'granted_by' => $user->id, // self for test
            'created_at' => now(),
            'updated_at' => now(),
        ]);
        
        // 4. Add direct DENY for perm1 (should override role)
        DB::table('user_permissions')->insert([
            'user_id' => $user->id,
            'permission_id' => $perm1->id,
            'effect' => 'deny',
            'granted_by' => $user->id,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $response = $this->actingAs($user, 'sanctum')->getJson('/api/auth/me');
        $effective = $response->json('data.effective_permissions');

        $this->assertContains('asset.create', $effective);
        $this->assertNotContains('asset.view', $effective);
    }

    public function test_temporal_permissions_are_respected()
    {
        $user = User::factory()->create();
        $perm = Permission::create(['id' => \Illuminate\Support\Str::uuid(), 'code' => 'asset.delete', 'description' => 'Delete assets']);

        // Future permission (not yet valid)
        DB::table('user_permissions')->insert([
            'user_id' => $user->id,
            'permission_id' => $perm->id,
            'effect' => 'allow',
            'valid_from' => now()->addDay(),
            'granted_by' => $user->id,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $response = $this->actingAs($user, 'sanctum')->getJson('/api/auth/me');
        $this->assertNotContains('asset.delete', $response->json('data.effective_permissions'));

        // Expired permission
        DB::table('user_permissions')->where('permission_id', $perm->id)->update([
            'valid_from' => now()->subDays(2),
            'valid_until' => now()->subDays(1),
        ]);

        $response = $this->actingAs($user, 'sanctum')->getJson('/api/auth/me');
        $this->assertNotContains('asset.delete', $response->json('data.effective_permissions'));

        // Valid permission
        DB::table('user_permissions')->where('permission_id', $perm->id)->update([
            'valid_from' => now()->subDays(1),
            'valid_until' => now()->addDays(1),
        ]);

        $response = $this->actingAs($user, 'sanctum')->getJson('/api/auth/me');
        $this->assertContains('asset.delete', $response->json('data.effective_permissions'));
    }
}
