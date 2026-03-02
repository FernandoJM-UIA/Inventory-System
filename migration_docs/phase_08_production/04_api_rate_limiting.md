# Task: Apply API Rate Limiting

## Objective
Configure Laravel's built-in rate limiting to protect the API from abuse, applying different limits to the login endpoint and authenticated endpoints.

## Context
Rate limiting is a mandatory production security control. The login endpoint is the most vulnerable to brute-force attacks and must have a strict limit. Authenticated API endpoints need a more generous but still enforced limit.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: Rate limit headers must be included in all responses
- Use Laravel's built-in `RateLimiter` facade — do NOT install third-party packages
- Rate limiter must use Redis as the backing store (`CACHE_DRIVER=redis` from Phase 08 Task 01)

## Inputs
- Redis container (Phase 01)
- `CACHE_DRIVER=redis` (Phase 08 Task 01)
- `routes/api.php` (Phase 05 Task 04)

## Expected Output
- Login endpoint: max **10 requests per minute per IP**
- Authenticated API endpoints: max **120 requests per minute per user ID**
- Throttled requests return HTTP **429** with `Retry-After` header
- Rate limit headers (`X-RateLimit-Limit`, `X-RateLimit-Remaining`) present on all API responses

## Required Schema (if database task)
N/A

## Implementation Steps
1. In `bootstrap/app.php` (or `AppServiceProvider::boot()`), register named rate limiters:
   ```php
   use Illuminate\Cache\RateLimiting\Limit;
   use Illuminate\Support\Facades\RateLimiter;

   RateLimiter::for('login', function (Request $request): Limit {
       return Limit::perMinute(10)->by($request->ip())->response(function () {
           return response()->json(['message' => 'Too many login attempts. Please try again later.'], 429);
       });
   });

   RateLimiter::for('api', function (Request $request): Limit {
       return $request->user()
           ? Limit::perMinute(120)->by($request->user()->id)
           : Limit::perMinute(10)->by($request->ip());
   });
   ```
2. Apply throttle middleware in `routes/api.php`:
   ```php
   Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:login');

   Route::prefix('v1')->middleware(['auth:sanctum', 'throttle:api'])->group(function () {
       // ... routes
   });
   ```

## Acceptance Criteria
- `POST /api/auth/login` returns HTTP 429 after 10 requests in 1 minute from the same IP.
- `GET /api/v1/assets` returns HTTP 429 after 120 requests in 1 minute from the same user.
- All API responses include `X-RateLimit-Limit` and `X-RateLimit-Remaining` headers.
- Throttled responses include `Retry-After` header.

## Validation Commands
```bash
# Verify throttle middleware applied to login route
docker compose exec app php artisan route:list | grep "auth/login"

# Verify throttle middleware applied to v1 routes
docker compose exec app php artisan route:list | grep "throttle"

# Test rate limit (run 11 times quickly — 11th should return 429)
for i in $(seq 1 11); do
  STATUS=$(curl -s -o /dev/null -w "%{http_code}" -X POST http://localhost:8080/api/auth/login \
    -H "Content-Type: application/json" \
    -d '{"email":"wrong@example.com","password":"wrong"}')
  echo "Request $i: $STATUS"
done

# Verify rate limit headers on API response
curl -v http://localhost:8080/api/v1/assets \
  -H "Authorization: Bearer VALID_TOKEN" 2>&1 | grep -i "x-ratelimit"
```
