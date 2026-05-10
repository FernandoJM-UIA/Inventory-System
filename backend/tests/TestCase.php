<?php

namespace Tests;

use App\Models\User;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    protected function tearDown(): void
    {
        // Flush the static permission cache between test methods to prevent
        // cross-test state bleed. The cache is intentionally static for
        // per-request efficiency but must be cleared between isolated tests.
        User::flushPermissionCache();

        parent::tearDown();
    }
}
