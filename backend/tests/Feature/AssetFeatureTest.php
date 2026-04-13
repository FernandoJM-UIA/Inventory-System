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

/**
 * Core asset management feature tests using seeded users.
 * All state transitions use PUT /api/assets/{id}/status.
 */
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

        $this->admin      = User::where('email', 'admin@university.edu')->first();
        $this->supervisor = User::where('email', 'supervisor@university.edu')->first();
        $this->employee   = User::where('email', 'employee@university.edu')->first();

        if (!$this->admin || !$this->supervisor || !$this->employee) {
            $this->markTestSkipped('Database seeder did not generate needed test users.');
        }
    }

    private function createDummyAsset(string $status = 'available'): Asset
    {
        $asset = Asset::create([
            'name'               => 'Test Asset ' . uniqid(),
            'uia_number'         => 'UIA-TEST-' . uniqid(),
            'category_id'        => Category::first()->id,
            'unit_of_measure_id' => UnitOfMeasure::first()->id,
            'location_id'        => Location::first()->id,
        ]);
        $asset->status = $status;
        $asset->save();
        return $asset;
    }

    // ── CRUD ──────────────────────────────────────────────────────────────

    public function test_admin_can_create_asset(): void
    {
        $response = $this->actingAs($this->admin, 'sanctum')->postJson('/api/assets', [
            'name'               => 'Dell XPS 15',
            'uia_number'         => 'UIA-DEL-999',
            'category_id'        => Category::first()->id,
            'unit_of_measure_id' => UnitOfMeasure::first()->id,
            'location_id'        => Location::first()->id,
        ]);

        $response->assertStatus(201)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.name', 'Dell XPS 15');

        $this->assertDatabaseHas('assets', ['uia_number' => 'UIA-DEL-999', 'status' => 'available']);
        $this->assertDatabaseHas('asset_history_logs', ['action' => 'created']);
    }

    public function test_employee_cannot_create_asset(): void
    {
        $response = $this->actingAs($this->employee, 'sanctum')->postJson('/api/assets', [
            'name'       => 'Dell XPS 15',
            'uia_number' => 'UIA-DEL-888',
        ]);
        $response->assertStatus(403);
    }

    public function test_admin_can_update_asset(): void
    {
        $asset = $this->createDummyAsset();

        $response = $this->actingAs($this->admin, 'sanctum')->putJson("/api/assets/{$asset->id}", [
            'name'       => 'Updated Asset Name',
            'uia_number' => $asset->uia_number,
        ]);

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.name', 'Updated Asset Name');

        $this->assertDatabaseHas('assets', ['id' => $asset->id, 'name' => 'Updated Asset Name']);
        $this->assertDatabaseHas('asset_history_logs', ['asset_id' => $asset->id, 'action' => 'updated']);
    }

    public function test_employee_cannot_update_asset(): void
    {
        $asset    = $this->createDummyAsset();
        $response = $this->actingAs($this->employee, 'sanctum')->putJson("/api/assets/{$asset->id}", ['name' => 'Hacked']);
        $response->assertStatus(403);
    }

    // ── Status Transitions (replaces /assign and /return) ─────────────────

    public function test_supervisor_can_change_asset_status(): void
    {
        $asset = $this->createDummyAsset();

        $response = $this->actingAs($this->supervisor, 'sanctum')
            ->putJson("/api/assets/{$asset->id}/status", [
                'status' => 'maintenance',
                'notes'  => 'Sending for repair',
            ]);

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.status', 'maintenance');

        $this->assertDatabaseHas('assets', ['id' => $asset->id, 'status' => 'maintenance']);
        $this->assertDatabaseHas('asset_history_logs', ['asset_id' => $asset->id, 'action' => 'status_changed']);
    }

    public function test_employee_cannot_change_asset_status(): void
    {
        $asset    = $this->createDummyAsset();
        $response = $this->actingAs($this->employee, 'sanctum')
            ->putJson("/api/assets/{$asset->id}/status", ['status' => 'maintenance']);
        $response->assertStatus(403);
    }

    public function test_cannot_set_same_status(): void
    {
        $asset = $this->createDummyAsset('available');

        $response = $this->actingAs($this->admin, 'sanctum')
            ->putJson("/api/assets/{$asset->id}/status", ['status' => 'available']);

        $response->assertStatus(422)
                 ->assertJsonPath('success', false);
    }

    public function test_admin_can_return_asset_sets_available(): void
    {
        $asset      = $this->createDummyAsset();
        $assignment = AssetAssignment::create([
            'asset_id'    => $asset->id,
            'user_id'     => $this->employee->id,
            'assigned_by' => $this->admin->id,
        ]);
        $asset->update(['status' => 'assigned']);

        $response = $this->actingAs($this->admin, 'sanctum')
            ->putJson("/api/assets/{$asset->id}/status", ['status' => 'available', 'notes' => 'Returned cleanly']);

        $response->assertStatus(200)->assertJsonPath('success', true);

        $this->assertDatabaseHas('assets', ['id' => $asset->id, 'status' => 'available']);
        $this->assertDatabaseMissing('asset_assignments', ['id' => $assignment->id, 'returned_at' => null]);
    }

    // ── Listing / Reading ─────────────────────────────────────────────────

    public function test_list_assets_works_with_pagination(): void
    {
        $this->createDummyAsset();
        $this->createDummyAsset();

        $response = $this->actingAs($this->admin, 'sanctum')->getJson('/api/assets');

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonStructure([
                     'data' => [
                         'data' => ['*' => ['id', 'name', 'uia_number', 'status', 'category']],
                         'links',
                         'meta',
                     ],
                 ]);
    }

    public function test_view_single_asset(): void
    {
        $asset    = $this->createDummyAsset();
        $response = $this->actingAs($this->admin, 'sanctum')->getJson("/api/assets/{$asset->id}");

        $response->assertStatus(200)
                 ->assertJsonPath('success', true)
                 ->assertJsonPath('data.id', $asset->id)
                 ->assertJsonPath('data.name', $asset->name);
    }
}
