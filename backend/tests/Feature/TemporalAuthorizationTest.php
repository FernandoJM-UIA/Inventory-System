<?php

namespace Tests\Feature;

use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Services\UserPermissionService;
use App\Support\PermissionInterval;
use Carbon\Carbon;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

/**
 * Comprehensive temporal authorization tests.
 *
 * Covers every rule in the multi-interval RBAC architecture:
 *   • Activation timing (future / current / expired)
 *   • Deny precedence (active only)
 *   • Idempotency / deduplication
 *   • effective_permissions contract
 *   • Targeted revocation
 *   • Timezone consistency (America/Mexico_City)
 */
class TemporalAuthorizationTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;
    protected User $employee;
    protected UserPermissionService $service;

    protected function setUp(): void
    {
        parent::setUp();
        $this->service  = new UserPermissionService();
        $this->admin    = User::factory()->create(['email' => 'admin@test.com']);
        $this->employee = User::factory()->create(['email' => 'employee@test.com']);
    }

    // =========================================================================
    // HELPER
    // =========================================================================

    private function permission(string $code): Permission
    {
        return Permission::firstOrCreate(
            ['code' => $code],
            ['description' => "Test permission: $code"]
        );
    }

    private function grantDirect(string $code, string $effect, ?string $from, ?string $until = null): void
    {
        $perm = $this->permission($code);
        DB::table('user_permissions')->insert([
            'id'            => \Illuminate\Support\Str::uuid(),
            'user_id'       => $this->employee->id,
            'permission_id' => $perm->id,
            'effect'        => $effect,
            'valid_from'    => $from,
            'valid_until'   => $until,
            'granted_by'    => $this->admin->id,
            'created_at'    => now(),
            'updated_at'    => now(),
        ]);
        $this->employee->clearPermissionCache();
    }

    // =========================================================================
    // PERMISSIONINTERVAL VALUE OBJECT
    // =========================================================================

    public function test_interval_value_object_active_when_no_bounds(): void
    {
        $interval = new PermissionInterval(null, null);
        $this->assertTrue($interval->isActive());
        $this->assertFalse($interval->isScheduled());
        $this->assertFalse($interval->isExpired());
        $this->assertEquals('active', $interval->status());
    }

    public function test_interval_value_object_scheduled_when_future_start(): void
    {
        $interval = new PermissionInterval(now()->addHour(), null);
        $this->assertFalse($interval->isActive());
        $this->assertTrue($interval->isScheduled());
        $this->assertEquals('scheduled', $interval->status());
    }

    public function test_interval_value_object_expired_when_past_end(): void
    {
        $interval = new PermissionInterval(now()->subDay(), now()->subHour());
        $this->assertFalse($interval->isActive());
        $this->assertFalse($interval->isScheduled());
        $this->assertTrue($interval->isExpired());
        $this->assertEquals('expired', $interval->status());
    }

    // =========================================================================
    // TEMPORAL ACTIVATION
    // =========================================================================

    public function test_future_allow_does_not_activate_early(): void
    {
        $this->permission('asset.view');
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addHour()->toDateTimeString());

        $this->assertFalse($this->employee->hasPermission('asset.view'));
        $this->assertNotContains('asset.view', $this->employee->getEffectivePermissions());

        // Advance clock
        Carbon::setTestNow(now()->addMinutes(61));
        $this->employee->clearPermissionCache();

        $this->assertTrue($this->employee->hasPermission('asset.view'));
        $this->assertContains('asset.view', $this->employee->getEffectivePermissions());
    }

    public function test_future_deny_does_not_block_role_access_early(): void
    {
        $perm = $this->permission('asset.view');
        $role = Role::create(['name' => 'viewer']);
        $role->permissions()->attach($perm);
        $this->employee->roles()->attach($role);

        // Verify currently allowed via role
        $this->assertTrue($this->employee->hasPermission('asset.view'));

        // Schedule a DENY for 1 hour from now
        $this->service->grant(
            $this->employee,
            'asset.view',
            $this->admin,
            now()->addHour()->toDateTimeString(),
            null,
            'deny'
        );
        $this->employee->clearPermissionCache();

        // Must still be allowed — future deny has NOT activated
        $this->assertTrue($this->employee->hasPermission('asset.view'));
        $this->assertContains('asset.view', $this->employee->getEffectivePermissions());

        // Advance past the deny activation
        Carbon::setTestNow(now()->addMinutes(61));
        $this->employee->clearPermissionCache();

        $this->assertFalse($this->employee->hasPermission('asset.view'));
        $this->assertNotContains('asset.view', $this->employee->getEffectivePermissions());
    }

    public function test_expired_allow_does_not_grant_access(): void
    {
        $this->permission('asset.view');
        // Interval ended 1 hour ago
        $this->grantDirect('asset.view', 'allow', now()->subDay()->toDateTimeString(), now()->subHour()->toDateTimeString());

        $this->assertFalse($this->employee->hasPermission('asset.view'));
        $this->assertNotContains('asset.view', $this->employee->getEffectivePermissions());
    }

    public function test_expired_deny_does_not_block_access(): void
    {
        $perm = $this->permission('asset.view');
        $role = Role::create(['name' => 'viewer']);
        $role->permissions()->attach($perm);
        $this->employee->roles()->attach($role);

        // Grant an already-expired deny
        $this->grantDirect('asset.view', 'deny', now()->subDay()->toDateTimeString(), now()->subHour()->toDateTimeString());

        // Role allow must still be active
        $this->assertTrue($this->employee->hasPermission('asset.view'));
    }

    public function test_past_valid_from_means_immediately_active(): void
    {
        $this->permission('asset.view');
        $pastTime = now()->subHours(3)->toDateTimeString();

        $this->service->grant(
            $this->employee,
            'asset.view',
            $this->admin,
            $pastTime // Past timestamp → should be immediately active
        );

        $record = DB::table('user_permissions')->where('user_id', $this->employee->id)->first();
        // valid_from is preserved in DB (not nulled) — authorization SQL handles it
        $this->assertNotNull($record->valid_from);

        // But authorization must treat it as ACTIVE (past start = already started)
        $this->assertTrue($this->employee->hasPermission('asset.view'));
    }

    // =========================================================================
    // DENY PRECEDENCE
    // =========================================================================

    public function test_active_deny_overrides_active_allow(): void
    {
        $this->permission('asset.view');
        $this->grantDirect('asset.view', 'allow', null);   // Active allow
        $this->grantDirect('asset.view', 'deny',  null);   // Active deny — must win

        $this->assertFalse($this->employee->hasPermission('asset.view'));
        $this->assertNotContains('asset.view', $this->employee->getEffectivePermissions());
    }

    public function test_active_deny_overrides_role_allow(): void
    {
        $perm = $this->permission('asset.view');
        $role = Role::create(['name' => 'viewer']);
        $role->permissions()->attach($perm);
        $this->employee->roles()->attach($role);

        $this->grantDirect('asset.view', 'deny', null);

        $this->assertFalse($this->employee->hasPermission('asset.view'));
        $this->assertNotContains('asset.view', $this->employee->getEffectivePermissions());
    }

    public function test_future_deny_does_not_override_active_allow(): void
    {
        $this->permission('asset.view');
        $this->grantDirect('asset.view', 'allow', null);
        $this->grantDirect('asset.view', 'deny',  now()->addHour()->toDateTimeString()); // Future — irrelevant now

        $this->assertTrue($this->employee->hasPermission('asset.view'));
    }

    // =========================================================================
    // SCHEDULING — Current allow + Future deny
    // =========================================================================

    public function test_current_allow_plus_future_deny_preserves_current_access(): void
    {
        $this->permission('asset.view');
        $this->service->grant($this->employee, 'asset.view', $this->admin, null, null, 'allow');
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addHour()->toDateTimeString(), null, 'deny');
        $this->employee->clearPermissionCache();

        // Now: only active allow — should be allowed
        $this->assertTrue($this->employee->hasPermission('asset.view'));

        // In the future: deny becomes active
        Carbon::setTestNow(now()->addMinutes(61));
        $this->employee->clearPermissionCache();
        $this->assertFalse($this->employee->hasPermission('asset.view'));
    }

    /**
     * Current deny + future allow: the future allow CLOSES the active deny at its valid_from.
     *
     * Timeline:
     *   T+0   → deny(valid_from=null, valid_until=T+1h)  ← auto-closed when allow inserted
     *         → allow(valid_from=T+1h, valid_until=null)  ← scheduled
     *
     *   Now (T+0): deny is active → blocked ✓
     *   T+61m: deny is expired, allow is active → GRANTED ✓
     *
     * This is the correct behavior: inserting a future allow signals the intent
     * "stop denying at T+1h and start allowing." The interval-closing logic
     * implements this intent automatically.
     */
    public function test_current_deny_plus_future_allow_transitions_correctly(): void
    {
        $this->permission('asset.view');
        $this->service->grant($this->employee, 'asset.view', $this->admin, null, null, 'deny');
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addHour()->toDateTimeString(), null, 'allow');
        $this->employee->clearPermissionCache();

        // Now: active deny → blocked
        $this->assertFalse($this->employee->hasPermission('asset.view'), 'Active deny must block access before allow activates');

        // At T+61min: deny is auto-closed (valid_until = valid_from of allow), allow is active
        Carbon::setTestNow(now()->addMinutes(61));
        $this->employee->clearPermissionCache();

        $this->assertTrue($this->employee->hasPermission('asset.view'), 'After transition, only allow is active — access must be granted');
        $this->assertContains('asset.view', $this->employee->getEffectivePermissions());
    }

    // =========================================================================
    // IDEMPOTENCY / DUPLICATION
    // =========================================================================

    public function test_identical_grant_calls_do_not_create_duplicates(): void
    {
        $perm = $this->permission('asset.view');
        $interval = now()->addHour()->toDateTimeString();

        // Call three times
        $this->service->grant($this->employee, 'asset.view', $this->admin, $interval);
        $this->service->grant($this->employee, 'asset.view', $this->admin, $interval);
        $this->service->grant($this->employee, 'asset.view', $this->admin, $interval);

        $count = DB::table('user_permissions')
            ->where('user_id', $this->employee->id)
            ->where('permission_id', $perm->id)
            ->count();

        $this->assertEquals(1, $count, 'Identical grants must be deduplicated to exactly one row');
    }

    public function test_different_intervals_for_same_permission_coexist(): void
    {
        $perm = $this->permission('asset.view');

        $this->service->grant($this->employee, 'asset.view', $this->admin, null, now()->addHour()->toDateTimeString());
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addHours(2)->toDateTimeString());

        $count = DB::table('user_permissions')
            ->where('user_id', $this->employee->id)
            ->where('permission_id', $perm->id)
            ->count();

        $this->assertEquals(2, $count, 'Two distinct intervals must create two rows');
    }

    // =========================================================================
    // EFFECTIVE PERMISSIONS CONTRACT
    // =========================================================================

    public function test_effective_permissions_returns_plain_array(): void
    {
        $this->permission('asset.view');
        $this->service->grant($this->employee, 'asset.view', $this->admin);

        $effective = $this->employee->getEffectivePermissions();

        $this->assertIsArray($effective);
        $this->assertNotEmpty($effective);
    }

    public function test_effective_permissions_does_not_include_scheduled(): void
    {
        $this->permission('asset.view');
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addHour()->toDateTimeString());

        $this->assertNotContains('asset.view', $this->employee->getEffectivePermissions());
    }

    public function test_effective_permissions_does_not_include_expired(): void
    {
        $this->permission('asset.view');
        $this->grantDirect('asset.view', 'allow', now()->subDay()->toDateTimeString(), now()->subHour()->toDateTimeString());

        $this->assertNotContains('asset.view', $this->employee->getEffectivePermissions());
    }

    public function test_effective_permissions_has_no_duplicates(): void
    {
        $perm = $this->permission('asset.view');
        $role = Role::create(['name' => 'viewer']);
        $role->permissions()->attach($perm);
        $this->employee->roles()->attach($role);

        // Also grant direct allow — could cause duplicate code in list
        $this->service->grant($this->employee, 'asset.view', $this->admin);

        $effective = $this->employee->getEffectivePermissions();
        $unique = array_unique($effective);

        $this->assertCount(count($unique), $effective, 'effective_permissions must not contain duplicate codes');
    }

    // =========================================================================
    // DIRECT PERMISSIONS API — STATUS FIELD
    // =========================================================================

    public function test_get_permissions_returns_status_on_each_interval(): void
    {
        $this->permission('asset.view');

        // Active (no bounds)
        $this->service->grant($this->employee, 'asset.view', $this->admin, null, now()->addHour()->toDateTimeString(), 'allow');
        // Scheduled (future start)
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addDay()->toDateTimeString(), null, 'deny');

        $data = $this->service->getPermissions($this->employee);
        $direct = collect($data['direct_permissions']);

        $this->assertTrue($direct->contains('status', 'active'));
        $this->assertTrue($direct->contains('status', 'scheduled'));
    }

    public function test_get_permissions_effective_is_active_only(): void
    {
        $this->permission('asset.view');
        $this->service->grant($this->employee, 'asset.view', $this->admin, null, null, 'allow');
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addHour()->toDateTimeString(), null, 'deny');

        $data = $this->service->getPermissions($this->employee);

        // Effective should include asset.view (active allow, future deny not yet active)
        $this->assertContains('asset.view', $data['effective_permissions']);
        $this->assertIsArray($data['effective_permissions']);
    }

    // =========================================================================
    // TARGETED REVOCATION
    // =========================================================================

    public function test_targeted_revoke_removes_only_specified_interval(): void
    {
        $this->permission('asset.view');

        // Two distinct intervals
        $this->service->grant($this->employee, 'asset.view', $this->admin, null, now()->addHour()->toDateTimeString(), 'allow');
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addDay()->toDateTimeString(), null, 'deny');

        $data = $this->service->getPermissions($this->employee);
        $this->assertCount(2, $data['direct_permissions']);

        $targetId = collect($data['direct_permissions'])->where('status', 'active')->first()['id'];
        $this->service->revoke($this->employee, 'asset.view', $targetId);

        $after = $this->service->getPermissions($this->employee);
        $this->assertCount(1, $after['direct_permissions']);
        $this->assertEquals('scheduled', $after['direct_permissions'][0]['status']);
    }

    public function test_broad_revoke_removes_all_intervals_for_code(): void
    {
        $this->permission('asset.view');
        $this->service->grant($this->employee, 'asset.view', $this->admin, null, null, 'allow');
        $this->service->grant($this->employee, 'asset.view', $this->admin, now()->addHour()->toDateTimeString(), null, 'deny');

        $this->service->revoke($this->employee, 'asset.view');

        $after = $this->service->getPermissions($this->employee);
        $this->assertEmpty($after['direct_permissions']);
    }

    // =========================================================================
    // TIMEZONE CONSISTENCY
    // =========================================================================

    public function test_timezone_is_mexico_city(): void
    {
        $this->assertEquals('America/Mexico_City', config('app.timezone'));
    }

    public function test_now_uses_app_timezone(): void
    {
        $carbonNow = now();
        $this->assertEquals('America/Mexico_City', $carbonNow->timezoneName);
    }

    public function test_permission_interval_uses_carbon_immutable(): void
    {
        $interval = new PermissionInterval(now()->addHour(), null);
        $this->assertInstanceOf(CarbonImmutable::class, $interval->validFrom);
    }

    // =========================================================================
    // REGRESSION — Deny-suppression edge cases (root cause: stale deny rows)
    // These cover the exact scenario where building.view allow was invisible
    // because orphaned deny rows from the blind-insert era remained active.
    // =========================================================================

    /**
     * Case 1 — Active allow only → permission granted.
     */
    public function test_regression_active_allow_only_grants_permission(): void
    {
        $this->permission('building.view');
        $this->grantDirect('building.view', 'allow', null);

        $this->assertTrue(
            $this->employee->hasPermission('building.view'),
            'Active allow with no deny must grant access'
        );
        $this->assertContains(
            'building.view',
            $this->employee->getEffectivePermissions(),
            'building.view must appear in effective_permissions'
        );
    }

    /**
     * Case 2 — Active allow + expired deny → permission granted.
     * The expired deny must be completely ignored.
     */
    public function test_regression_active_allow_plus_expired_deny_grants_permission(): void
    {
        $this->permission('building.view');
        $this->grantDirect('building.view', 'allow', null);
        $this->grantDirect('building.view', 'deny',  now()->subDay()->toDateTimeString(), now()->subHour()->toDateTimeString());

        $this->assertTrue(
            $this->employee->hasPermission('building.view'),
            'Expired deny must not suppress active allow'
        );
        $this->assertContains(
            'building.view',
            $this->employee->getEffectivePermissions(),
            'building.view must appear in effective_permissions despite expired deny'
        );
    }

    /**
     * Case 3 — Active allow + scheduled deny → permission granted.
     * A future deny must never affect current authorization.
     */
    public function test_regression_active_allow_plus_scheduled_deny_grants_permission(): void
    {
        $this->permission('building.view');
        $this->grantDirect('building.view', 'allow', null);
        $this->grantDirect('building.view', 'deny',  now()->addHour()->toDateTimeString());

        $this->assertTrue(
            $this->employee->hasPermission('building.view'),
            'Scheduled (future) deny must not suppress active allow'
        );
        $this->assertContains(
            'building.view',
            $this->employee->getEffectivePermissions(),
            'building.view must appear in effective_permissions despite scheduled deny'
        );
    }

    /**
     * Case 4 — Active allow + active deny → permission DENIED.
     * Deny wins. This is the intended behavior.
     */
    public function test_regression_active_allow_plus_active_deny_denies_permission(): void
    {
        $this->permission('building.view');
        $this->grantDirect('building.view', 'allow', null);
        $this->grantDirect('building.view', 'deny',  null);

        $this->assertFalse(
            $this->employee->hasPermission('building.view'),
            'Active deny must override active allow'
        );
        $this->assertNotContains(
            'building.view',
            $this->employee->getEffectivePermissions(),
            'building.view must NOT appear in effective_permissions when active deny exists'
        );
    }

    /**
     * Case 5 — Duplicate active allow rows → permission granted exactly once.
     * Multiple identical active allow rows must produce exactly one entry,
     * not multiple entries and not cause unexpected precedence behavior.
     */
    public function test_regression_duplicate_active_allows_grant_permission_once(): void
    {
        $this->permission('building.view');
        // Insert 3 identical active allow rows (simulating old blind-insert era)
        for ($i = 0; $i < 3; $i++) {
            $perm = $this->permission('building.view');
            DB::table('user_permissions')->insert([
                'id'            => \Illuminate\Support\Str::uuid(),
                'user_id'       => $this->employee->id,
                'permission_id' => $perm->id,
                'effect'        => 'allow',
                'valid_from'    => null,
                'valid_until'   => null,
                'granted_by'    => $this->admin->id,
                'created_at'    => now(),
                'updated_at'    => now(),
            ]);
        }
        $this->employee->clearPermissionCache();

        $this->assertTrue(
            $this->employee->hasPermission('building.view'),
            'Duplicate allow rows must still grant access'
        );

        $effective = $this->employee->getEffectivePermissions();
        $this->assertContains('building.view', $effective);

        $count = array_count_values($effective)['building.view'] ?? 0;
        $this->assertEquals(1, $count, 'building.view must appear exactly once in effective_permissions');
    }
}
