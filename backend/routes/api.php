<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\AssetController;

Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/user', function (Request $request) {
        return $request->user();
    });

    // Asset Endpoints
    Route::get('/assets', [AssetController::class, 'index'])->middleware('permission:asset.view');
    Route::get('/assets/{asset}', [AssetController::class, 'show'])->middleware('permission:asset.view');
    Route::post('/assets', [AssetController::class, 'store'])->middleware('permission:asset.create');
    Route::put('/assets/{asset}', [AssetController::class, 'update'])->middleware('permission:asset.update');
    
    // Asset Actions
    Route::post('/assets/{asset}/assign', [AssetController::class, 'assign'])->middleware('permission:asset.assign');
    Route::post('/assets/{asset}/return', [AssetController::class, 'return'])->middleware('permission:asset.return');
});


