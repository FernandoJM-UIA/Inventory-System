<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\AssetController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\UserPermissionController;
use App\Http\Controllers\Api\DashboardController;

Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::prefix('auth')->group(function () {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::get('/me',      [AuthController::class, 'me']);
    });
    
    // Legacy fallback for compatibility
    Route::get('/user', function (Request $request) {
        return $request->user();
    });

    // ── Dashboard ─────────────────────────────────────────────────────────
    Route::get('/dashboard/overview', [DashboardController::class, 'overview'])
        ->middleware('permission:asset.view|asset.view.team|asset.view.own');
    Route::get('/dashboard/activity', [DashboardController::class, 'recentActivity'])
        ->middleware('permission:asset.view|asset.view.team|asset.view.own');

    // ── Asset Endpoints ───────────────────────────────────────────────────
    Route::get('/assets',             [AssetController::class, 'index'])  ->middleware('permission:asset.view|asset.view.team|asset.view.own');
    Route::get('/assets/{asset}',     [AssetController::class, 'show'])   ->middleware('permission:asset.view|asset.view.team|asset.view.own');
    Route::post('/assets/bulk-status',[AssetController::class, 'bulkStatus'])->middleware('permission:asset.change_status');
    Route::post('/assets',            [AssetController::class, 'store'])  ->middleware('permission:asset.create');
    Route::put('/assets/{asset}',     [AssetController::class, 'update']) ->middleware('permission:asset.update');
    Route::delete('/assets/{asset}',  [AssetController::class, 'destroy'])->middleware('permission:asset.delete');

    // ── Asset Status (unified) ────────────────────────────────────────────
    Route::put('/assets/{asset}/status',  [AssetController::class, 'changeStatus'])->middleware('permission:asset.change_status');

    // ── Asset History & Assignments ───────────────────────────────────────
    Route::get('/assets/{asset}/history',     [AssetController::class, 'history'])->middleware('permission:asset.view|asset.view.team|asset.view.own|asset.history.view|asset.history.view.own');
    Route::get('/assets/{asset}/assignments', [AssetController::class, 'assignments'])->middleware('permission:asset.view|asset.view.team|asset.view.own|asset.history.view|asset.history.view.own');

    // ── User Endpoints ────────────────────────────────────────────────────
    Route::get('/users',               [UserController::class, 'index']  )->middleware('permission:user.view|user.view.team');
    Route::get('/users/{user}',        [UserController::class, 'show']   )->middleware('permission:user.view|user.view.team');
    Route::post('/users',              [UserController::class, 'store']  )->middleware('permission:user.create');
    Route::put('/users/{user}',        [UserController::class, 'update'] )->middleware('permission:user.update|user.update.team');
    Route::delete('/users/{user}',     [UserController::class, 'destroy'])->middleware('permission:user.delete');
    
    // ── User Assets ───────────────────────────────────────────────────────
    // ── User Assignments (Backwards compatible alias) ────────────────────
    Route::get('/users/{user}/assignments', [UserController::class, 'assets'])->middleware('permission:user.view|user.view.team|user.view.own');
    Route::get('/users/{user}/assets',      [UserController::class, 'assets'])->middleware('permission:user.view|user.view.team|user.view.own');
    Route::get('/users/{user}/history',     [UserController::class, 'history'])->middleware('permission:user.view|user.view.team|user.view.own');

    // ── User Permission Endpoints ─────────────────────────────────────────
    Route::get('/users/{user}/permissions',    [UserPermissionController::class, 'show']  )->middleware('permission:user.view.permissions|user.view.team|user.view');
    Route::post('/users/{user}/permissions',   [UserPermissionController::class, 'grant'] )->middleware('permission:user.permission.grant');
    Route::delete('/users/{user}/permissions', [UserPermissionController::class, 'revoke'])->middleware('permission:user.permission.revoke');

    // ── Lookup/Reference Tables ───────────────────────────────────────────
    Route::apiResource('categories',  \App\Http\Controllers\Api\LookupController::class)->except(['show'])->parameters(['categories' => 'category'])->middleware([
        'index'   => 'permission:category.view',
        'store'   => 'permission:category.create',
        'update'  => 'permission:category.update',
        'destroy' => 'permission:category.delete',
    ]);
    Route::get('categories/{category}', [\App\Http\Controllers\Api\LookupController::class, 'categoriesShow'])->middleware('permission:category.view');
    Route::get('categories', [\App\Http\Controllers\Api\LookupController::class, 'categoriesIndex'])->middleware('permission:category.view');
    Route::post('categories', [\App\Http\Controllers\Api\LookupController::class, 'categoriesStore'])->middleware('permission:category.create');
    Route::put('categories/{category}', [\App\Http\Controllers\Api\LookupController::class, 'categoriesUpdate'])->middleware('permission:category.update');
    Route::delete('categories/{category}', [\App\Http\Controllers\Api\LookupController::class, 'categoriesDestroy'])->middleware('permission:category.delete');

    
    Route::get('units', [\App\Http\Controllers\Api\LookupController::class, 'unitsIndex'])->middleware('permission:unit.view');
    Route::get('units/{unit}', [\App\Http\Controllers\Api\LookupController::class, 'unitsShow'])->middleware('permission:unit.view');
    Route::post('units', [\App\Http\Controllers\Api\LookupController::class, 'unitsStore'])->middleware('permission:unit.create');
    Route::put('units/{unit}', [\App\Http\Controllers\Api\LookupController::class, 'unitsUpdate'])->middleware('permission:unit.update');
    Route::delete('units/{unit}', [\App\Http\Controllers\Api\LookupController::class, 'unitsDestroy'])->middleware('permission:unit.delete');

    Route::get('locations', [\App\Http\Controllers\Api\LookupController::class, 'locationsIndex'])->middleware('permission:location.view');
    Route::get('locations/{location}', [\App\Http\Controllers\Api\LookupController::class, 'locationsShow'])->middleware('permission:location.view');
    Route::post('locations', [\App\Http\Controllers\Api\LookupController::class, 'locationsStore'])->middleware('permission:location.create');
    Route::put('locations/{location}', [\App\Http\Controllers\Api\LookupController::class, 'locationsUpdate'])->middleware('permission:location.update');
    Route::delete('locations/{location}', [\App\Http\Controllers\Api\LookupController::class, 'locationsDestroy'])->middleware('permission:location.delete');

    Route::get('buildings', [\App\Http\Controllers\Api\LookupController::class, 'buildingsIndex'])->middleware('permission:building.view');
    Route::get('buildings/{building}', [\App\Http\Controllers\Api\LookupController::class, 'buildingsShow'])->middleware('permission:building.view');
    Route::post('buildings', [\App\Http\Controllers\Api\LookupController::class, 'buildingsStore'])->middleware('permission:building.create');
    Route::put('buildings/{building}', [\App\Http\Controllers\Api\LookupController::class, 'buildingsUpdate'])->middleware('permission:building.update');
    Route::delete('buildings/{building}', [\App\Http\Controllers\Api\LookupController::class, 'buildingsDestroy'])->middleware('permission:building.delete');

    Route::get('levels', [\App\Http\Controllers\Api\LookupController::class, 'levelsIndex'])->middleware('permission:level.view');
    Route::get('levels/{level}', [\App\Http\Controllers\Api\LookupController::class, 'levelsShow'])->middleware('permission:level.view');
    Route::post('levels', [\App\Http\Controllers\Api\LookupController::class, 'levelsStore'])->middleware('permission:level.create');
    Route::put('levels/{level}', [\App\Http\Controllers\Api\LookupController::class, 'levelsUpdate'])->middleware('permission:level.update');
    Route::delete('levels/{level}', [\App\Http\Controllers\Api\LookupController::class, 'levelsDestroy'])->middleware('permission:level.delete');

    Route::get('departments', [\App\Http\Controllers\Api\LookupController::class, 'departmentsIndex'])->middleware('permission:department.view');
    Route::get('departments/{department}', [\App\Http\Controllers\Api\LookupController::class, 'departmentsShow'])->middleware('permission:department.view');
    Route::post('departments', [\App\Http\Controllers\Api\LookupController::class, 'departmentsStore'])->middleware('permission:department.create');
    Route::put('departments/{department}', [\App\Http\Controllers\Api\LookupController::class, 'departmentsUpdate'])->middleware('permission:department.update');
    Route::delete('departments/{department}', [\App\Http\Controllers\Api\LookupController::class, 'departmentsDestroy'])->middleware('permission:department.delete');
});
