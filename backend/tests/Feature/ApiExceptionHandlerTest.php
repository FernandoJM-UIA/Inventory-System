<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\WithFaker;
use Tests\TestCase;

class ApiExceptionHandlerTest extends TestCase
{
    public function test_404_not_found_returns_standard_json_format(): void
    {
        $response = $this->getJson('/api/non-existent-route');

        $response->assertStatus(404)
                 ->assertJsonPath('success', false)
                 ->assertJsonPath('message', 'Record not found.');
    }

    public function test_401_unauthenticated_returns_standard_json_format(): void
    {
        $response = $this->getJson('/api/user');

        $response->assertStatus(401)
                 ->assertJsonPath('success', false)
                 ->assertJsonPath('message', 'Unauthenticated.');
    }
}
