<?php

require __DIR__ . '/../vendor/autoload.php';
$app = require_once __DIR__ . '/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

use App\Models\User;
use App\Models\Permission;
use App\Services\UserPermissionService;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

// 1. SET CONTEXT
$email = 'employee@university.edu';
$user = User::where('email', $email)->first();
$admin = User::where('email', 'admin@perm.test')->first() ?? User::factory()->create(['email' => 'admin@perm.test']);

$permCode = 'building.view';
$validFromStr = '2026-05-09 23:55:00';

echo "--- DATETIME INVESTIGATION ---\n";
echo "Incoming String: $validFromStr\n";

// Current Laravel context
echo "App Timezone: " . config('app.timezone') . "\n";
echo "Carbon Now: " . now()->toIso8601String() . "\n";
echo "DB Current Session Timezone: " . DB::select("SELECT CURRENT_SETTING('TIMEZONE')")[0]->current_setting . "\n";
echo "DB NOW(): " . DB::select("SELECT NOW()")[0]->now . "\n";

// Parsing
$parsed = Carbon::parse($validFromStr);
echo "Parsed Carbon: " . $parsed->toIso8601String() . " (Timezone: " . $parsed->timezoneName . ")\n";

// 2. SIMULATE GRANT
echo "\n--- GRANT SIMULATION ---\n";
$service = new UserPermissionService();
$service->grant($user, $permCode, $admin, $validFromStr, null, 'allow');

$record = DB::table('user_permissions')
    ->where('user_id', $user->id)
    ->orderBy('created_at', 'DESC')
    ->first();

echo "DB Stored valid_from: " . $record->valid_from . "\n";

// 3. RETRIEVE
echo "\n--- RETRIEVAL INVESTIGATION ---\n";
$perms = $service->getPermissions($user);

$relevant = collect($perms['direct_permissions'])->where('code', $permCode)->last();

echo "API Serialized valid_from: " . $relevant['valid_from'] . "\n";
echo "Calculated Status: " . $relevant['status'] . "\n";
echo "In effective_permissions: " . (in_array($permCode, is_array($perms['effective_permissions']) ? $perms['effective_permissions'] : $perms['effective_permissions']->toArray()) ? 'YES' : 'NO') . "\n";

echo "\n--- DUPLICATION INVESTIGATION ---\n";
echo "Total direct_permissions count: " . count($perms['direct_permissions']) . "\n";
$counts = collect($perms['direct_permissions'])->groupBy('code')->map->count();
echo "Counts by code:\n";
foreach ($counts as $code => $count) {
    echo "  $code: $count\n";
}

echo "\n--- hasPermission() TRACE ---\n";
DB::enableQueryLog();
$user->clearPermissionCache();
$has = $user->hasPermission($permCode);
$queries = DB::getQueryLog();
echo "hasPermission Result: " . ($has ? 'TRUE' : 'FALSE') . "\n";
echo "SQL Generated:\n";
foreach ($queries as $q) {
    echo "  " . $q['query'] . " [" . implode(',', $q['bindings']) . "]\n";
}

