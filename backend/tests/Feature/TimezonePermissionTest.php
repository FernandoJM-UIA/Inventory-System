<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Permission;
use App\Models\Department;
use Carbon\Carbon;

class TimezonePermissionTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $employee;

    protected function setUp(): void
    {
        parent::setUp();

        $dept = Department::create(['name' => 'IT']);
        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'User',
            'email' => 'admin@tz.test', 'password' => 'secret',
            'department_id' => $dept->id,
        ]);
        $this->employee = User::create([
            'first_name' => 'Emp', 'last_name' => 'User',
            'email' => 'emp@tz.test', 'password' => 'secret',
            'department_id' => $dept->id,
        ]);

        // Grant administrative rights
        $pGrant = Permission::create(['code' => 'user.permission.grant', 'description' => 'Grant']);
        $pViewP = Permission::create(['code' => 'user.view.permissions', 'description' => 'View Perms']);
        
        \DB::table('user_permissions')->insert([
            ['id' => \Str::uuid(), 'user_id' => $this->admin->id, 'permission_id' => $pGrant->id, 'effect' => 'allow', 'granted_by' => $this->admin->id, 'created_at' => now(), 'updated_at' => now()],
            ['id' => \Str::uuid(), 'user_id' => $this->admin->id, 'permission_id' => $pViewP->id, 'effect' => 'allow', 'granted_by' => $this->admin->id, 'created_at' => now(), 'updated_at' => now()],
        ]);
    }

    public function test_application_uses_mexico_city_timezone(): void
    {
        $this->assertEquals('America/Mexico_City', config('app.timezone'));
        $this->assertEquals(-6, Carbon::now()->getOffset() / 3600);
    }

    public function test_naive_permission_activation_in_local_time(): void
    {
        $perm = Permission::create(['code' => 'test.view', 'description' => 'test']);
        
        // 1. Set permission to start 5 minutes in the FUTURE local time
        $futureTime = Carbon::now()->addMinutes(5)->format('Y-m-d H:i:s');
        
        $this->actingAs($this->admin)->postJson("/api/users/{$this->employee->id}/permissions", [
            'permissions' => [
                [
                    'code' => 'test.view',
                    'effect' => 'allow',
                    'valid_from' => $futureTime
                ]
            ]
        ])->assertStatus(200);

        // 2. Access should be FALSE now
        $this->employee->clearPermissionCache();
        $this->assertFalse($this->employee->fresh()->hasPermission('test.view'), 'Permission should not be active yet');

        // 3. Travel to 6 minutes in the future
        Carbon::setTestNow(Carbon::now()->addMinutes(6));

        // 4. Access should be TRUE now
        $this->employee->clearPermissionCache();
        $this->assertTrue($this->employee->fresh()->hasPermission('test.view'), 'Permission should be active now');
        
        Carbon::setTestNow(); // Reset
    }

    public function test_serialization_includes_timezone_offset(): void
    {
        $perm = Permission::create(['code' => 'test.view', 'description' => 'test']);
        $startTime = '2026-05-10 10:00:00';
        Carbon::setTestNow(Carbon::parse('2026-05-10 11:00:00'));

        $this->actingAs($this->admin)->postJson("/api/users/{$this->employee->id}/permissions", [
            'permissions' => [
                [
                    'code' => 'test.view',
                    'effect' => 'allow',
                    'valid_from' => $startTime
                ]
            ]
        ]);

        $response = $this->getJson("/api/users/{$this->employee->id}/permissions");
        Carbon::setTestNow(); // Reset
        
        $response->assertStatus(200);
        
        $direct = $response->json('data.direct_permissions.0');
        $this->assertEquals('test.view', $direct['code']);
        
        // Should contain the -06:00 offset
        $this->assertStringContainsString('2026-05-10T10:00:00-06:00', $direct['valid_from']);
    }
}
