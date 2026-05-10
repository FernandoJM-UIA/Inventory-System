<?php

namespace Tests\Feature;

use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Carbon\Carbon;
use Tests\TestCase;
use Illuminate\Foundation\Testing\RefreshDatabase;

class PermissionSchedulingTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;
    protected User $employee;

    protected function setUp(): void
    {
        parent::setUp();
        
        $this->admin = User::factory()->create();
        $this->employee = User::factory()->create();
        
        // Ensure Mexico City timezone is used
        config(['app.timezone' => 'America/Mexico_City']);
        Carbon::setTestNow(Carbon::parse('2026-05-10 12:00:00'));
    }

    public function test_future_deny_does_not_block_current_role_allow()
    {
        $perm = Permission::create(['code' => 'building.view', 'description' => 'View buildings']);
        $role = Role::create(['name' => 'editor']);
        $role->permissions()->attach($perm);
        $this->employee->roles()->attach($role);

        // Verify currently allowed
        $this->assertTrue($this->employee->hasPermission('building.view'));

        // Create a FUTURE deny (starts in 1 hour)
        $this->employee->directPermissions()->attach($perm, [
            'id' => \Illuminate\Support\Str::uuid(),
            'effect' => 'deny',
            'valid_from' => now()->addHour(),
        ]);

        // Case B FIX: Should still be allowed now (deny is future)
        $this->employee->clearPermissionCache();
        $this->assertTrue($this->employee->hasPermission('building.view'), 'Future deny should not block current role allow');

        // Travel to the future
        Carbon::setTestNow(now()->addHours(2));
        $this->employee->clearPermissionCache();

        // Should now be blocked
        $this->assertFalse($this->employee->hasPermission('building.view'), 'Deny should be active after valid_from');
    }

    public function test_multi_interval_preserves_current_direct_allow()
    {
        $perm = Permission::create(['code' => 'asset.create', 'description' => 'Create assets']);
        
        // 1. Grant direct allow NOW
        $service = new \App\Services\UserPermissionService();
        $service->grant($this->employee, 'asset.create', $this->admin, now()->subDay()->toDateTimeString(), null, 'allow');

        $this->assertTrue($this->employee->fresh()->hasPermission('asset.create'));

        // 2. Schedule a FUTURE deny (simulating API call)
        $service->grant($this->employee, 'asset.create', $this->admin, now()->addHour()->toDateTimeString(), null, 'deny');

        // The current allow should still be there (it's a separate row now)
        $this->employee->clearPermissionCache();
        $this->assertTrue($this->employee->hasPermission('asset.create'), 'Scheduling a future deny should preserve current direct allow via separate record');
        
        // 3. Travel to future - Deny wins
        Carbon::setTestNow(now()->addHours(2));
        $this->employee->clearPermissionCache();
        $this->assertFalse($this->employee->hasPermission('asset.create'), 'Deny should win among multiple active direct permissions');
    }
}
