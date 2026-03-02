# Task: Implement Optimistic Locking on Asset

## Objective
Implement the optimistic locking pattern on the `Asset` Eloquent model using the `lock_version` column, with an `updateLocked()` method that detects concurrent write conflicts and returns HTTP 409 when a version mismatch occurs.

## Context
Multiple users may attempt to update the same asset simultaneously. Optimistic locking resolves this without database-level write locks by comparing the `lock_version` at update time. If the version in the database no longer matches the version the client submitted, the update is rejected with a 409 Conflict response — preserving data integrity without blocking reads.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: `lock_version` column must already exist (Task 05)
- `updateLocked()` must be atomic — use a WHERE clause on `lock_version` to prevent TOCTOU race conditions.

## Inputs
- `Asset` Eloquent model (Phase 03 Task 01)
- `assets.lock_version` column (Phase 02 Task 05)

## Expected Output
- `Asset` model has a public `updateLocked(array $attributes, int $expectedVersion): bool` method
- Concurrent update conflict throws a custom `OptimisticLockException`
- API controller catches `OptimisticLockException` and returns HTTP 409

## Required Schema (if database task)
N/A — Uses existing `lock_version` column.

## Implementation Steps
1. Create the custom exception:
   ```bash
   docker compose exec app php artisan make:exception OptimisticLockException
   ```
2. Inside the exception:
   ```php
   class OptimisticLockException extends \RuntimeException
   {
       public function __construct(string $message = 'The resource was modified by another request. Please refresh and try again.')
       {
           parent::__construct($message, 409);
       }
   }
   ```
3. Add `updateLocked()` to `app/Models/Asset.php`:
   ```php
   public function updateLocked(array $attributes, int $expectedVersion): bool
   {
       $updated = static::where('id', $this->id)
           ->where('lock_version', $expectedVersion)
           ->update(array_merge($attributes, [
               'lock_version' => $expectedVersion + 1,
               'updated_at'   => now(),
           ]));

       if ($updated === 0) {
           throw new \App\Exceptions\OptimisticLockException();
       }

       $this->fill($attributes);
       $this->lock_version = $expectedVersion + 1;

       return true;
   }
   ```
4. In `app/Exceptions/Handler.php`, register a response for `OptimisticLockException`:
   ```php
   $this->renderable(function (OptimisticLockException $e, Request $request) {
       return response()->json(['message' => $e->getMessage()], 409);
   });
   ```

## Acceptance Criteria
- `updateLocked()` method exists on the `Asset` model.
- Calling `updateLocked()` with a mismatched `expectedVersion` throws `OptimisticLockException`.
- `OptimisticLockException` is registered in the exception handler and returns HTTP 409.
- A successful `updateLocked()` increments `lock_version` by exactly 1 in the database.
- The update is atomic — it uses a single `UPDATE WHERE id = ? AND lock_version = ?` query.

## Validation Commands
```bash
# Verify updateLocked method exists
grep "updateLocked" backend/app/Models/Asset.php

# Verify OptimisticLockException exists
ls backend/app/Exceptions/OptimisticLockException.php

# Verify handler registration
grep "OptimisticLockException" backend/app/Exceptions/Handler.php

# Functional test via tinker (requires at least one asset in DB)
docker compose exec app php artisan tinker --execute="
\$asset = App\Models\Asset::first();
if (\$asset) {
    try {
        \$asset->updateLocked(['name' => 'test'], 9999);
        echo 'ERROR: no exception';
    } catch (App\Exceptions\OptimisticLockException \$e) {
        echo 'OK: ' . \$e->getMessage();
    }
}
"
```
