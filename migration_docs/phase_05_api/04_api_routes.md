# Task: Setup API Routes in routes/api.php

## Objective
Define all API route groups in `routes/api.php`, applying the `auth:sanctum` middleware to all protected routes and organizing routes by resource.

## Context
A well-structured `routes/api.php` makes the API contract readable and auditable. All routes must be protected by `auth:sanctum` except the login endpoint defined in Phase 04.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A
- All routes must be prefixed with `/api/v1/` (versioned)
- No route must be accessible without a Bearer token except `POST /api/auth/login`

## Inputs
- `AuthController` (Phase 04 Task 02)
- `AssetController`, `UserController`, `AssetHistoryLogController` (Phase 05 Task 02)

## Expected Output
Complete `routes/api.php` defining all routes listed below.

## Route Table

| Method | URI | Controller | Auth Required |
|---|---|---|---|
| POST | `/api/auth/login` | `AuthController@login` | No |
| POST | `/api/auth/logout` | `AuthController@logout` | Yes |
| GET | `/api/v1/assets` | `AssetController@index` | Yes |
| POST | `/api/v1/assets` | `AssetController@store` | Yes |
| GET | `/api/v1/assets/{asset}` | `AssetController@show` | Yes |
| PATCH | `/api/v1/assets/{asset}/status` | `AssetController@updateStatus` | Yes |
| POST | `/api/v1/assets/{asset}/assign` | `AssetController@assign` | Yes |
| DELETE | `/api/v1/assets/{asset}` | `AssetController@destroy` | Yes |
| GET | `/api/v1/assets/{asset}/history` | `AssetHistoryLogController@index` | Yes |
| GET | `/api/v1/users` | `UserController@index` | Yes |
| POST | `/api/v1/users` | `UserController@store` | Yes |
| GET | `/api/v1/users/{user}` | `UserController@show` | Yes |
| PATCH | `/api/v1/users/{user}` | `UserController@update` | Yes |
| DELETE | `/api/v1/users/{user}` | `UserController@destroy` | Yes |

## Required Schema (if database task)
N/A

## Implementation Steps
1. Open `backend/routes/api.php`.
2. Define auth routes outside versioned prefix:
   ```php
   Route::post('/auth/login', [AuthController::class, 'login']);
   Route::middleware('auth:sanctum')->post('/auth/logout', [AuthController::class, 'logout']);
   ```
3. Wrap all v1 resource routes in versioned middleware group:
   ```php
   Route::prefix('v1')->middleware('auth:sanctum')->group(function () {
       Route::apiResource('assets', AssetController::class)->except(['update']);
       Route::patch('assets/{asset}/status', [AssetController::class, 'updateStatus']);
       Route::post('assets/{asset}/assign', [AssetController::class, 'assign']);
       Route::get('assets/{asset}/history', [AssetHistoryLogController::class, 'index']);
       Route::apiResource('users', UserController::class);
   });
   ```

## Acceptance Criteria
- `php artisan route:list` shows all 14 routes defined above.
- All `/api/v1/*` routes require `auth:sanctum` middleware.
- `POST /api/auth/login` does NOT require auth middleware.
- No route returns 404 when called with correct method.

## Validation Commands
```bash
# List all routes
docker compose exec app php artisan route:list

# Count protected routes (should be 13)
docker compose exec app php artisan route:list | grep "sanctum" | wc -l

# Verify login route has no auth middleware
docker compose exec app php artisan route:list | grep "auth/login"

# Test unauthenticated access returns 401
curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/api/v1/assets
```
