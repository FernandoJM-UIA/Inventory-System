<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
use App\Models\User;
use App\Models\Department;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_login_success()
    {
        $dept = Department::firstOrCreate(['name' => 'IT']);
        $user = User::create([
            'first_name' => 'John',
            'last_name' => 'Doe',
            'email' => 'john@test.com',
            'password' => 'password123',
            'department_id' => $dept->id
        ]);

        $response = $this->postJson('/api/login', [
            'email' => 'john@test.com',
            'password' => 'password123'
        ]);

        $response->assertStatus(200)
                 ->assertJsonStructure(['success', 'data' => ['token', 'user']]);
    }

    public function test_login_fail()
    {
        $response = $this->postJson('/api/login', [
            'email' => 'nonexistent@test.com',
            'password' => 'wrong'
        ]);

        $response->assertStatus(401);
    }

    public function test_access_protected_route()
    {
        $response = $this->getJson('/api/assets');
        $response->assertStatus(401);
    }
}
