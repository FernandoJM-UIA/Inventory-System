<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\AssetController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\UserPermissionController;

Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/user', function (Request $request) {
        return $request->user();
    });

    // ── Asset Endpoints ───────────────────────────────────────────────────
    Route::get('/assets',             [AssetController::class, 'index'])  ->middleware('permission:asset.view|asset.view.team|asset.view.own');
    Route::get('/assets/{asset}',     [AssetController::class, 'show'])   ->middleware('permission:asset.view|asset.view.team|asset.view.own');
    Route::post('/assets',            [AssetController::class, 'store'])  ->middleware('permission:asset.create');
    Route::put('/assets/{asset}',     [AssetController::class, 'update']) ->middleware('permission:asset.update');

    // ── Asset Status (unified — replaces assign + return) ─────────────────
    Route::put('/assets/{asset}/status',  [AssetController::class, 'changeStatus'])->middleware('permission:asset.change_status');

    // ── Asset History ─────────────────────────────────────────────────────
    Route::get('/assets/{asset}/history', [AssetController::class, 'history'])->middleware('permission:asset.view|asset.view.team|asset.view.own|asset.history.view|asset.history.view.own');

    // ── User Endpoints ────────────────────────────────────────────────────
    Route::get('/users',          [UserController::class, 'index']  )->middleware('permission:user.view|user.view.team');
    Route::get('/users/{user}',   [UserController::class, 'show']   )->middleware('permission:user.view|user.view.team');
    Route::post('/users',         [UserController::class, 'store']  )->middleware('permission:user.create');
    Route::put('/users/{user}',   [UserController::class, 'update'] )->middleware('permission:user.update|user.update.team');
    Route::delete('/users/{user}',[UserController::class, 'destroy'])->middleware('permission:user.delete');

    // ── User Permission Endpoints ─────────────────────────────────────────
    Route::get('/users/{user}/permissions',    [UserPermissionController::class, 'show']  )->middleware('permission:user.view.permissions|user.view.team|user.view');
    Route::post('/users/{user}/permissions',   [UserPermissionController::class, 'grant'] )->middleware('permission:user.permission.grant');
    Route::delete('/users/{user}/permissions', [UserPermissionController::class, 'revoke'])->middleware('permission:user.permission.revoke');
});
