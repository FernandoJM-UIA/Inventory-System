<?php

namespace Tests\Feature;

use App\Models\Asset;
use App\Models\Category;
use App\Models\Location;
use App\Models\UnitOfMeasure;
use App\Models\User;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Role;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class MediaStabilizationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('public');
        
        // Manual seeding for speed and isolation
        $this->seed(\Database\Seeders\PermissionSeeder::class);
        $this->seed(\Database\Seeders\RoleSeeder::class);
        $this->seed(\Database\Seeders\RolePermissionSeeder::class);
    }

    private function setupFullLocation()
    {
        $dept = Department::create(['name' => 'IT ' . uniqid()]);
        $bldg = Building::create(['name' => 'B' . uniqid(), 'department_id' => $dept->id]);
        $level = Level::create(['name' => 'L' . uniqid(), 'building_id' => $bldg->id]);
        return Location::create(['name' => 'Loc' . uniqid(), 'level_id' => $level->id]);
    }

    /** @test */
    public function it_uploads_asset_image_and_generates_correct_url()
    {
        $adminRole = Role::where('name', 'admin')->first();
        $user = User::factory()->create();
        $user->roles()->attach($adminRole->id);

        $category = Category::factory()->create();
        $uom = UnitOfMeasure::factory()->create();
        $location = $this->setupFullLocation();

        $file = UploadedFile::fake()->image('asset.jpg');
        $uiaNumber = 'UIA-' . uniqid();

        $response = $this->actingAs($user)
            ->postJson('/api/assets', [
                'name' => 'Test Asset',
                'uia_number' => $uiaNumber,
                'category_id' => $category->id,
                'location_id' => $location->id,
                'unit_of_measure_id' => $uom->id,
                'image' => $file,
            ]);

        if ($response->status() !== 201) { dump($response->json()); }
        $response->assertStatus(201);
        
        $asset = Asset::where('uia_number', $uiaNumber)->first();
        $this->assertNotNull($asset->image_url);
        
        // Verify URL contains the path segment at least
        $response->assertJsonPath('data.image_url', fn($url) => str_contains($url, '/storage/' . $asset->image_url));
        
        Storage::disk('public')->assertExists($asset->image_url);
    }

    /** @test */
    public function it_preserves_asset_image_when_updating_metadata_without_new_image()
    {
        $adminRole = Role::where('name', 'admin')->first();
        $user = User::factory()->create();
        $user->roles()->attach($adminRole->id);
        
        $location = $this->setupFullLocation();
        $asset = Asset::factory()->create([
            'image_url' => 'assets/existing.webp',
            'location_id' => $location->id
        ]);
        Storage::disk('public')->put('assets/existing.webp', 'dummy content');

        $response = $this->actingAs($user)
            ->putJson("/api/assets/{$asset->id}", [
                'name' => 'Updated Asset Name',
            ]);

        if ($response->status() !== 200) { dump($response->json()); }
        $response->assertStatus(200);
        $asset->refresh();

        $this->assertEquals('assets/existing.webp', $asset->image_url);
    }

    /** @test */
    public function it_uploads_user_profile_image()
    {
        $adminRole = Role::where('name', 'admin')->first();
        $admin = User::factory()->create();
        $admin->roles()->attach($adminRole->id);

        $dept = Department::create(['name' => 'Dept ' . uniqid()]);
        $file = UploadedFile::fake()->image('profile.png');
        $email = 'user_' . uniqid() . '@example.com';

        $response = $this->actingAs($admin)
            ->postJson('/api/users', [
                'first_name' => 'John',
                'last_name' => 'Doe',
                'email' => $email,
                'password' => 'password123',
                'password_confirmation' => 'password123',
                'department_id' => $dept->id,
                'employee_number' => 'EMP-' . uniqid(),
                'role' => 'employee',
                'image' => $file,
            ]);

        if ($response->status() !== 201) { dump($response->json()); }
        $response->assertStatus(201);
        
        $user = User::where('email', $email)->first();
        $this->assertNotNull($user->profile_image_url);
        Storage::disk('public')->assertExists($user->profile_image_url);
    }

    /** @test */
    public function it_preserves_user_profile_image_on_update()
    {
        $adminRole = Role::where('name', 'admin')->first();
        $admin = User::factory()->create();
        $admin->roles()->attach($adminRole->id);

        $dept = Department::create(['name' => 'Dept ' . uniqid()]);
        $user = User::factory()->create([
            'profile_image_url' => 'users/avatar.webp',
            'department_id' => $dept->id
        ]);
        Storage::disk('public')->put('users/avatar.webp', 'dummy content');

        $response = $this->actingAs($admin)
            ->putJson("/api/users/{$user->id}", [
                'first_name' => 'Jane Updated',
            ]);

        if ($response->status() !== 200) { dump($response->json()); }
        $response->assertStatus(200);
        $user->refresh();

        $this->assertEquals('users/avatar.webp', $user->profile_image_url);
    }
}
