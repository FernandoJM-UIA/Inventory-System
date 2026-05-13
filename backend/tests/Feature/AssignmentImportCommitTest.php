<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Role;
use App\Models\Permission;
use App\Models\AssignmentImportSession;
use App\Models\Asset;
use App\Models\Department;
use App\Models\Category;

class AssignmentImportCommitTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $dept = Department::create(['name' => 'Admin Dept']);

        // Create Admin with permissions
        $this->admin = User::create([
            'first_name' => 'Admin',
            'last_name' => 'User',
            'email' => 'admin@example.com',
            'password' => 'secret',
            'is_active' => true,
            'department_id' => $dept->id,
        ]);

        $role = Role::create(['name' => 'admin']);
        $p1 = Permission::create(['code' => 'import.assignments.create']);
        $p2 = Permission::create(['code' => 'import.assignments.commit']);
        $p3 = Permission::create(['code' => 'import.assignments.view']);
        $p4 = Permission::create(['code' => 'asset.view']);
        $p5 = Permission::create(['code' => 'user.view']);
        $p6 = Permission::create(['code' => 'asset.create']);
        $p7 = Permission::create(['code' => 'asset.update']);
        $p8 = Permission::create(['code' => 'user.create']);
        $p9 = Permission::create(['code' => 'asset.change_status']);
        
        $role->permissions()->sync([$p1->id, $p2->id, $p3->id, $p4->id, $p5->id, $p6->id, $p7->id, $p8->id, $p9->id]);
        $this->admin->roles()->attach($role->id);

        // Seed some basic data
        Role::create(['name' => 'employee']);
    }

    public function test_full_import_commit_lifecycle(): void
    {
        $payload = [
            'items' => [
                [
                    'employee_name' => 'John Doe',
                    'employee_number' => 'EMP-001',
                    'email' => 'john@example.com',
                    'department' => 'Engineering',
                    'assets' => [
                        [
                            'uia_number' => 'UIA-COMM-001',
                            'description' => 'Laptop Dell',
                            'category' => 'Laptops',
                            'location' => 'Main Office',
                            'serial_number' => 'SN12345'
                        ]
                    ]
                ]
            ]
        ];

        // 1. Create Session (Trigger Reconciliation)
        $resp = $this->actingAs($this->admin)
            ->postJson('/api/imports/assignments', $payload);
        
        $resp->assertStatus(201);
        $sessionId = $resp->json('session.id');
        $this->assertNotNull($sessionId);

        // 2. Commit Session
        $commitResp = $this->actingAs($this->admin)
            ->postJson("/api/imports/assignments/{$sessionId}/commit");

        $commitResp->assertStatus(200);
        $commitResp->assertJsonPath('report.users_created', 1);
        $commitResp->assertJsonPath('report.assets_created', 1);
        $commitResp->assertJsonPath('report.processed_items', 1);

        // 3. Verify Database State
        $this->assertDatabaseHas('users', [
            'email' => 'john@example.com',
            'employee_number' => 'EMP-001',
            'is_active' => false,
            'must_change_password' => true
        ]);

        $this->assertDatabaseHas('assets', [
            'uia_number' => 'UIA-COMM-001',
            'status' => 'assigned'
        ]);

        $asset = Asset::where('uia_number', 'UIA-COMM-001')->first();
        $user = User::where('email', 'john@example.com')->first();

        $this->assertDatabaseHas('asset_assignments', [
            'asset_id' => $asset->id,
            'user_id' => $user->id,
            'returned_at' => null
        ]);

        // 4. Verify Session status
        $this->assertEquals('completed', AssignmentImportSession::find($sessionId)->status);
    }

    public function test_commit_rollback_on_failure(): void
    {
        // Create an asset that already exists to trigger a duplicate error if we try to create it again as "is_new"
        $cat = Category::create(['name' => 'Laptops']);
        $unit = \App\Models\UnitOfMeasure::create(['name' => 'Piece', 'abbreviation' => 'pc']);
        $loc = \App\Models\Location::create(['name' => 'Office']);
        $existingAsset = Asset::create([
            'uia_number' => 'UIA-FAIL-001',
            'name' => 'Existing',
            'category_id' => $cat->id,
            'unit_of_measure_id' => $unit->id,
            'location_id' => $loc->id,
            'status' => 'available'
        ]);

        $session = AssignmentImportSession::create([
            'user_id' => $this->admin->id,
            'status' => 'pending',
            'raw_payload' => [],
            'reconciled_data' => [
                [
                    'user' => [
                        'is_new' => true,
                        'name' => 'Fail User',
                        'email' => 'fail@example.com',
                        'employee_number' => 'FAIL-001',
                        'department_name' => 'Engineering'
                    ],
                    'assets' => [
                        [
                            'is_new' => true, // Attempt to create as new even though it exists
                            'uia_number' => 'UIA-FAIL-001',
                            'description' => 'Failing Asset',
                            'category_name' => 'Laptops',
                            'location_name' => 'Office'
                        ]
                    ]
                ]
            ],
            'stats' => []
        ]);

        $resp = $this->actingAs($this->admin)
            ->postJson("/api/imports/assignments/{$session->id}/commit");

        $resp->assertStatus(422);
        $this->assertStringContainsString('Commit failed', $resp->json('message'));

        // Verify Rollback: User should NOT exist
        $this->assertDatabaseMissing('users', ['email' => 'fail@example.com']);
    }
}
