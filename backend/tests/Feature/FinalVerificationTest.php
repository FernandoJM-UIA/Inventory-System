<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\WithFaker;
use Tests\TestCase;
use App\Models\User;
use App\Models\Asset;
use App\Models\Category;
use App\Models\Location;
use App\Models\UnitOfMeasure;
use App\Models\Permission;

class FinalVerificationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        // Seed necessary roles and permissions
        $this->artisan('db:seed', ['--class' => 'PermissionSeeder']);
        $this->artisan('db:seed', ['--class' => 'RoleSeeder']);
        $this->artisan('db:seed', ['--class' => 'RolePermissionSeeder']);
    }

    public function test_supervisor_asset_visibility()
    {
        // 1. Create a Supervisor
        $supervisor = User::factory()->create();
        $supervisorRole = \App\Models\Role::where('name', 'supervisor')->first();
        $supervisor->roles()->attach($supervisorRole);
        $supervisor->load('roles'); // ensure roles are loaded for permission check logic
        $supervisor->clearPermissionCache();

        // 2. Create a Team Member — ensure string ID is passed
        $employee = User::factory()->create(['manager_id' => (string) $supervisor->id]);
        $employeeRole = \App\Models\Role::firstOrCreate(['name' => 'employee']);
        
        // Manual role/permission setup for total control
        $viewTeamPerm = Permission::firstOrCreate(['code' => 'asset.view.team']);
        $supervisorRole->permissions()->syncWithoutDetaching([$viewTeamPerm->id]);
        
        $employee->roles()->attach($employeeRole);
        $employee->load('roles');
        $employee->clearPermissionCache();

        // 3. Create an unrelated user
        $unrelated = User::factory()->create();
        
        // 4. Create assets
        $category = Category::first() ?? Category::factory()->create();
        $location = Location::first() ?? Location::factory()->create();
        $unit = UnitOfMeasure::first() ?? UnitOfMeasure::factory()->create();

        $assetTeam = Asset::factory()->create([
            'status' => 'assigned',
            'category_id' => $category->id,
            'location_id' => $location->id,
            'unit_of_measure_id' => $unit->id,
        ]);
        \App\Models\AssetAssignment::create([
            'asset_id' => $assetTeam->id,
            'user_id' => $employee->id,
            'assigned_by' => $supervisor->id,
        ]);

        $assetOther = Asset::factory()->create([
            'status' => 'assigned',
            'category_id' => $category->id,
            'location_id' => $location->id,
            'unit_of_measure_id' => $unit->id,
        ]);
        \App\Models\AssetAssignment::create([
            'asset_id' => $assetOther->id,
            'user_id' => $unrelated->id,
            'assigned_by' => $supervisor->id, // Supervisor or Admin, irrelevant for this isolation test
        ]);

        // 5. Test API
        $response = $this->actingAs($supervisor)->getJson('/api/assets');

        $response->assertStatus(200);
        // Assets are paginated, so they are in data.data
        $ids = collect($response->json('data.data'))->pluck('id')->toArray();
        
        $this->assertContains($assetTeam->id, $ids, 'Supervisor should see their team member\'s asset');
        $this->assertNotContains($assetOther->id, $ids, 'Supervisor should NOT see an unrelated user\'s asset');
    }

    public function test_new_assignment_status_persists_notes()
    {
        $admin = User::factory()->create();
        $adminRole = \App\Models\Role::where('name', 'admin')->first();
        $admin->roles()->attach($adminRole);

        $employee = User::factory()->create();
        
        $asset = Asset::factory()->create([
            'status' => 'available',
        ]);

        $response = $this->actingAs($admin)->putJson("/api/assets/{$asset->id}/status", [
            'status' => 'assigned',
            'assigned_to' => $employee->id,
            'notes' => 'Setup for new hire'
        ]);

        $response->assertStatus(200);
        $this->assertEquals('assigned', $response->json('data.status'));

        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $asset->id,
            'user_id' => $employee->id,
            'notes' => 'Setup for new hire',
        ]);

        // Flexible check for history log notes (since it contains JSON metadata now)
        $log = \App\Models\AssetHistoryLog::where('asset_id', $asset->id)
            ->where('action', 'status_changed')
            ->first();

        $this->assertNotNull($log);
        $this->assertStringContainsString("Status changed from 'available' to 'assigned'", $log->notes);
        $this->assertStringContainsString("Assigned to: {$employee->email}", $log->notes);
        $this->assertStringContainsString("Setup for new hire", $log->notes);
    }
}
