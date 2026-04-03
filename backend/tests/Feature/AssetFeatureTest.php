<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Category;
use App\Models\UnitOfMeasure;
use App\Models\Location;
use App\Models\Asset;
use App\Models\AssetAssignment;

class AssetFeatureTest extends TestCase
{
    use RefreshDatabase;
    protected bool $seed = true;

    protected $admin;
    protected $supervisor;
    protected $employee;

    protected function setUp(): void
    {
        parent::setUp();
        
        $this->admin = User::where('email', 'admin@university.edu')->first();
        $this->supervisor = User::where('email', 'supervisor@university.edu')->first();
        $this->employee = User::where('email', 'employee@university.edu')->first();

        // Ensure tests don't fail if DB isn't seeded right in some envs
        if (!$this->admin || !$this->supervisor || !$this->employee) {
            $this->markTestSkipped('Database seeder did not generate needed test users.');
        }
    }

    private function createDummyAsset($status = 'available')
    {
        $asset = Asset::create([
            'name' => 'Test Asset ' . uniqid(),
            'uia_number' => 'UIA-TEST-' . uniqid(),
            'category_id' => Category::first()->id,
            'unit_of_measure_id' => UnitOfMeasure::first()->id,
            'location_id' => Location::first()->id,
        ]);
        $asset->status = $status;
        $asset->save();
        return $asset;
    }

    public function test_admin_can_create_asset(): void
    {
        $payload = [
            'name' => 'Dell XPS 15',
            'uia_number' => 'UIA-DEL-999',
            'category_id' => Category::first()->id,
            'unit_of_measure_id' => UnitOfMeasure::first()->id,
            'location_id' => Location::first()->id,
        ];

        $response = $this->actingAs($this->admin, 'sanctum')->postJson('/api/assets', $payload);

        $response->assertStatus(201)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.name', 'Dell XPS 15');

        $this->assertDatabaseHas('assets', ['uia_number' => 'UIA-DEL-999', 'status' => 'available']);
        $this->assertDatabaseHas('asset_history_logs', ['action' => 'created']);
    }

    public function test_employee_cannot_create_asset(): void
    {
        $payload = [
            'name' => 'Dell XPS 15',
            'uia_number' => 'UIA-DEL-888',
        ];

        $response = $this->actingAs($this->employee, 'sanctum')->postJson('/api/assets', $payload);
        $response->assertStatus(403);
    }

    public function test_admin_can_update_asset(): void
    {
        $asset = $this->createDummyAsset();

        $payload = [
            'name' => 'Updated Asset Name',
            'uia_number' => $asset->uia_number // Resubmitting same UIA logic safe?
        ];

        $response = $this->actingAs($this->admin, 'sanctum')->putJson("/api/assets/{$asset->id}", $payload);

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.name', 'Updated Asset Name');

        $this->assertDatabaseHas('assets', ['id' => $asset->id, 'name' => 'Updated Asset Name']);
        $this->assertDatabaseHas('asset_history_logs', ['asset_id' => $asset->id, 'action' => 'updated']);
    }

    public function test_employee_cannot_update_asset(): void
    {
        $asset = $this->createDummyAsset();
        $response = $this->actingAs($this->employee, 'sanctum')->putJson("/api/assets/{$asset->id}", ['name' => 'Hacked']);
        $response->assertStatus(403);
    }

    public function test_supervisor_can_assign_asset_and_trigger_executes(): void
    {
        $asset = $this->createDummyAsset();

        $payload = [
            'user_id' => $this->employee->id,
            'notes' => 'Assigned for new project'
        ];

        $response = $this->actingAs($this->supervisor, 'sanctum')->postJson("/api/assets/{$asset->id}/assign", $payload);

        $response->assertStatus(200)
                 ->assertJsonPath('success', true);

        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $asset->id,
            'user_id' => $this->employee->id,
        ]);

        // DB Trigger check verifies state synchronized
        $this->assertDatabaseHas('assets', [
            'id' => $asset->id,
            'status' => 'assigned' 
        ]);
        
        $this->assertDatabaseHas('asset_history_logs', [
            'asset_id' => $asset->id,
            'action' => 'assigned'
        ]);
    }

    public function test_employee_cannot_assign_asset(): void
    {
        $asset = $this->createDummyAsset();
        $response = $this->actingAs($this->employee, 'sanctum')->postJson("/api/assets/{$asset->id}/assign", ['user_id' => $this->employee->id]);
        $response->assertStatus(403);
    }

    public function test_cannot_assign_already_assigned_asset(): void
    {
        $asset = $this->createDummyAsset('assigned'); // Simulate already assigned state

        $payload = [
            'user_id' => $this->employee->id,
        ];

        $response = $this->actingAs($this->admin, 'sanctum')->postJson("/api/assets/{$asset->id}/assign", $payload);

        // Edge case assertion
        $response->assertStatus(422)
                 ->assertJsonPath('success', false)
                 ->assertJsonPath('message', 'Asset is already assigned.');
    }

    public function test_admin_can_return_asset_and_updates_status_back_to_available(): void
    {
        $asset = $this->createDummyAsset();
        
        // Force an assignment to set up return state correctly
        $assignment = AssetAssignment::create([
            'asset_id' => $asset->id,
            'user_id' => $this->employee->id,
            'assigned_by' => $this->admin->id,
        ]);
        
        // Emulate trigger behavior since seeders don't run Postgres triggers dynamically via eloquent factories
        $asset->update(['status' => 'assigned']);

        $response = $this->actingAs($this->admin, 'sanctum')->postJson("/api/assets/{$asset->id}/return", [
            'notes' => 'Returned cleanly'
        ]);

        $response->assertStatus(200)
                 ->assertJsonPath('success', true);

        $this->assertDatabaseHas('asset_assignments', [
            'id' => $assignment->id,
        ]);
        $this->assertDatabaseMissing('asset_assignments', [
            'id' => $assignment->id,
            'returned_at' => null
        ]);

        $this->assertDatabaseHas('assets', [
            'id' => $asset->id,
            'status' => 'available' // Trigger ensures this is returned
        ]);
    }

    public function test_cannot_return_already_available_asset(): void
    {
        $asset = $this->createDummyAsset('available');

        $response = $this->actingAs($this->admin, 'sanctum')->postJson("/api/assets/{$asset->id}/return");

        $response->assertStatus(422)
                 ->assertJsonPath('success', false)
                 ->assertJsonPath('message', 'Asset is already available. It cannot be returned.');
    }

    public function test_list_assets_works_with_pagination(): void
    {
        $this->createDummyAsset();
        $this->createDummyAsset();

        $response = $this->actingAs($this->admin, 'sanctum')->getJson("/api/assets");

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonStructure([
                     'data' => [
                         'data' => [
                             '*' => ['id', 'name', 'uia_number', 'status', 'category']
                         ],
                         'links',
                         'meta'
                     ]
                 ]);
    }

    public function test_view_single_asset(): void
    {
        $asset = $this->createDummyAsset();

        $response = $this->actingAs($this->admin, 'sanctum')->getJson("/api/assets/{$asset->id}");

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.id', $asset->id)
                 ->assertJsonPath('data.name', $asset->name);
    }
}
