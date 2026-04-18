<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\Department;
use App\Models\Asset;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;
use App\Models\Building;
use App\Models\Level;

/**
 * End-to-end permission lifecycle:
 *  1. User without permission → denied
 *  2. Admin grants direct permission
 *  3. User retries → success
 *  4. Admin revokes permission
 *  5. User retries → denied
 */
class PermissionWorkflowTest extends TestCase
{
    use RefreshDatabase;

    protected $admin;
    protected $subject;   // The user receiving/losing permissions
    protected $asset;
    protected $dept;

    protected function setUp(): void
    {
        parent::setUp();

        $this->dept = Department::firstOrCreate(['name' => 'Workflow']);
        $bldg = Building::firstOrCreate(['name' => 'WF-Block'], ['department_id' => $this->dept->id]);
        $lvl  = Level::firstOrCreate(['name' => 'WF-L1'],      ['building_id'   => $bldg->id]);

        $this->admin = User::create([
            'first_name' => 'Admin', 'last_name' => 'WF',
            'email' => 'adminwf@workflow.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        $this->subject = User::create([
            'first_name' => 'Subject', 'last_name' => 'WF',
            'email' => 'subjectwf@workflow.test', 'password' => 'secret',
            'department_id' => $this->dept->id,
        ]);

        // Admin role with all permission-management rights + asset.view
        $adminRole   = Role::firstOrCreate(['name' => 'admin']);
        $pGrant      = Permission::firstOrCreate(['code' => 'user.permission.grant']);
        $pRevoke     = Permission::firstOrCreate(['code' => 'user.permission.revoke']);
        $pViewPerms  = Permission::firstOrCreate(['code' => 'user.view.permissions']);
        $pAssetView  = Permission::firstOrCreate(['code' => 'asset.view']);

        $adminRole->permissions()->syncWithoutDetaching([
            $pGrant->id, $pRevoke->id, $pViewPerms->id, $pAssetView->id,
        ]);
        $this->admin->roles()->syncWithoutDetaching([$adminRole->id]);

        // Subject: no roles, no permissions to start
        $cat  = Category::firstOrCreate(['name' => 'WF-Cat']);
        $unit = UnitOfMeasure::firstOrCreate(['name' => 'WF-Unit'], ['abbreviation' => 'wfu']);
        $loc  = Location::firstOrCreate(['name' => 'WF-Room'], ['level_id' => $lvl->id]);

        $this->asset = Asset::create([
            'name'               => 'Workflow Asset',
            'uia_number'         => 'UIA-WF-001',
            'category_id'        => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id'        => $loc->id,
        ]);
    }

    public function test_full_permission_grant_revoke_lifecycle(): void
    {
        // ── STEP 1: Subject has no access ──────────────────────────────────
        $this->actingAs($this->subject)
            ->getJson('/api/assets')
            ->assertStatus(403);

        // ── STEP 2: Admin grants asset.view directly ───────────────────────
        $response = $this->actingAs($this->admin)
            ->postJson("/api/users/{$this->subject->id}/permissions", [
                'permission_code' => 'asset.view',
            ]);

        $response->assertStatus(200);
        $this->assertContains('asset.view', $response->json('data.effective_permissions'));

        // Clear instance cache before next request
        $this->subject->clearPermissionCache();

        // ── STEP 3: Subject retries → success ─────────────────────────────
        $this->actingAs($this->subject)
            ->getJson('/api/assets')
            ->assertStatus(200);

        // ── STEP 4: Admin revokes asset.view ──────────────────────────────
        $revoke = $this->actingAs($this->admin)
            ->deleteJson("/api/users/{$this->subject->id}/permissions", [
                'permission_code' => 'asset.view',
            ]);

        $revoke->assertStatus(200);
        $this->assertNotContains('asset.view', $revoke->json('data.effective_permissions'));

        // Clear instance cache before next request
        $this->subject->clearPermissionCache();

        // ── STEP 5: Subject retries → denied again ─────────────────────────
        $this->actingAs($this->subject)
            ->getJson('/api/assets')
            ->assertStatus(403);
    }
}
