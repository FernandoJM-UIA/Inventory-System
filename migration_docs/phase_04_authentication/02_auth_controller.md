# Task: Implement AuthController (Mobile Login + Token Generation)

## Objective
Create `app/Http/Controllers/Api/AuthController.php` with `login` and `logout` endpoints that issue and revoke Sanctum Bearer tokens for mobile clients.

## Context
The Flutter mobile client authenticates by exchanging credentials for a Bearer token. This token must be returned as a JSON response. The `logout` endpoint must revoke the token server-side, not just delete it on the client.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: `users`, `personal_access_tokens` only
- Must not introduce breaking changes: N/A (new controller)
- Do NOT use cookies or sessions. JSON token response only.
- Token must be named `'mobile'`
- `is_active = false` users must be rejected with HTTP 403.

## Inputs
- `users` table (Phase 02 Task 04)
- `personal_access_tokens` table (Phase 04 Task 01)
- Sanctum installed (Phase 04 Task 01)

## Expected Output
- `app/Http/Controllers/Api/AuthController.php` with `login()` and `logout()` methods
- `POST /api/auth/login` route returns Bearer token on success
- `POST /api/auth/logout` route revokes current token

## Required Schema (if database task)
N/A

## API Contract

### POST /api/auth/login

**Request:**
```json
{
  "email": "user@example.com",
  "password": "secret"
}
```

**Success Response (200):**
```json
{
  "token": "1|xxxxxxxxxxxxxxxx",
  "user": {
    "id": "uuid",
    "name": "Full Name",
    "email": "user@example.com"
  }
}
```

**Failure Responses:**
- `401` — Invalid credentials
- `403` — Account is inactive (`is_active = false`)
- `422` — Validation error (missing fields)

### POST /api/auth/logout (requires Bearer token)

**Success Response (200):**
```json
{ "message": "Logged out successfully." }
```

## Implementation Steps
1. Generate controller:
   ```bash
   docker compose exec app php artisan make:controller Api/AuthController
   ```
2. Implement `login()`:
   ```php
   public function login(Request $request): JsonResponse
   {
       $credentials = $request->validate([
           'email'    => 'required|email',
           'password' => 'required|string',
       ]);

       if (!Auth::attempt($credentials)) {
           return response()->json(['message' => 'Invalid credentials.'], 401);
       }

       $user = Auth::user();

       if (!$user->is_active) {
           Auth::logout();
           return response()->json(['message' => 'Account is inactive.'], 403);
       }

       $token = $user->createToken('mobile')->plainTextToken;

       return response()->json([
           'token' => $token,
           'user'  => $user->only(['id', 'name', 'email']),
       ]);
   }
   ```
3. Implement `logout()`:
   ```php
   public function logout(Request $request): JsonResponse
   {
       $request->user()->currentAccessToken()->delete();
       return response()->json(['message' => 'Logged out successfully.']);
   }
   ```
4. Register routes in `routes/api.php`:
   ```php
   Route::post('/auth/login', [AuthController::class, 'login']);
   Route::middleware('auth:sanctum')->post('/auth/logout', [AuthController::class, 'logout']);
   ```

## Acceptance Criteria
- `POST /api/auth/login` with valid credentials returns HTTP 200 with token.
- `POST /api/auth/login` with invalid credentials returns HTTP 401.
- `POST /api/auth/login` for inactive user returns HTTP 403.
- `POST /api/auth/logout` with valid Bearer token returns HTTP 200 and deletes the token row.
- Token row in `personal_access_tokens` is deleted after logout (not just expired).

## Validation Commands
```bash
# Verify controller exists
ls backend/app/Http/Controllers/Api/AuthController.php

# Verify routes registered
docker compose exec app php artisan route:list | grep "auth/"

# Test login (requires seeded superadmin user)
curl -s -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"superadmin@example.com","password":"change_me_immediately"}' | python3 -m json.tool

# Test invalid credentials
curl -s -o /dev/null -w "%{http_code}" -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"wrong@example.com","password":"wrong"}'
```
