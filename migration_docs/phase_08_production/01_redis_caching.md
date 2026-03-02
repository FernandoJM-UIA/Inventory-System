# Task: Implement Redis Caching for User Permissions

## Objective
Cache each user's resolved permission set in Redis with a configurable TTL, so the Gate does not query the database on every authorization check.

## Context
Without caching, every `Gate::check()` call triggers multiple DB queries: `user → user_has_roles → roles → role_has_permissions → permissions`. Under load, this degrades performance. Redis caching resolves this by storing the permission array per user and invalidating it when roles change.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes (Redis container from Phase 01)
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: Cache must be invalidated when a user's roles change
- Cache TTL: ⚠ REQUIRES HUMAN CONFIRMATION: What TTL is acceptable? Suggested default: 3600 seconds (1 hour).
- Cache key format: `user_permissions:{user_id}`

## Inputs
- Redis service running (Phase 01 Task 03–04)
- `AuthServiceProvider` with Gate logic (Phase 03 Task 03)
- `User` model with roles relationship (Phase 03 Task 01)

## Expected Output
- Gate `define()` closures read permissions from Redis cache before querying DB
- Cache is invalidated when roles are assigned/revoked for a user
- `CACHE_DRIVER=redis` set in `backend/.env`

## Required Schema (if database task)
N/A

## Implementation Steps
1. Set in `backend/.env`:
   ```
   CACHE_DRIVER=redis
   REDIS_HOST=redis
   REDIS_PORT=6379
   ```
2. Update `AuthServiceProvider` Gate definition to use cache:
   ```php
   Gate::define($permission->value, function (User $user) use ($permission): bool {
       $cacheKey = "user_permissions:{$user->id}";

       $permissions = Cache::remember($cacheKey, 3600, function () use ($user): array {
           return $user->roles()
               ->with('permissions')
               ->get()
               ->flatMap(fn($role) => $role->permissions->pluck('name'))
               ->unique()
               ->values()
               ->toArray();
       });

       return in_array($permission->value, $permissions, true);
   });
   ```
3. In the role assignment logic (wherever roles are attached/detached), add cache invalidation:
   ```php
   Cache::forget("user_permissions:{$userId}");
   ```

## Acceptance Criteria
- `CACHE_DRIVER=redis` is set in `.env`.
- First `Gate::check()` for a user writes to Redis.
- Subsequent `Gate::check()` calls do NOT hit the database (verify via query log).
- Cache key `user_permissions:{uuid}` exists in Redis after first check.
- Cache is invalidated when `user_has_roles` changes for that user.

## Validation Commands
```bash
# Verify CACHE_DRIVER
grep "CACHE_DRIVER=redis" backend/.env

# Verify Redis connectivity
docker compose exec app php artisan tinker --execute="echo Cache::store('redis')->get('test') === null ? 'Redis OK' : 'Redis has data';"

# Verify cache key exists after a Gate check (run after login and an auth check)
docker compose exec redis redis-cli KEYS "user_permissions:*"

# Verify query count drops after cache warms up
docker compose exec app php artisan tinker --execute="
DB::enableQueryLog();
Gate::forUser(App\Models\User::first())->check('assets.view');
Gate::forUser(App\Models\User::first())->check('assets.view');
echo count(DB::getQueryLog()) . ' queries on second check (should be 0 if cached)';
"
```
