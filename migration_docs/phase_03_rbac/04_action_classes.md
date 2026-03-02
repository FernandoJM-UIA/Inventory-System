# Task: Write Strict Action Classes for State Mutation

## Objective
Create single-responsibility Action classes for every state-mutating operation on assets. Each Action class encapsulates validation, business rule enforcement, database write, and history log creation as a single atomic unit.

## Context
Direct controller → model mutations enable business logic drift. Action classes enforce that every state change always produces a history log entry, always checks permissions, and always applies optimistic locking — without relying on controller authors to do so correctly.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: N/A (new files)
- Every Action must write to `asset_history_logs` — no exceptions
- Every Action must use `Asset::updateLocked()` for mutation — never `Asset::update()` directly
- Actions must throw `OptimisticLockException` on version mismatch (from Task 02)

## Inputs
- `Asset` model with `updateLocked()` (Task 02)
- `AssetHistoryLog` model (Task 01)
- `OptimisticLockException` (Task 02)

## Expected Output
Action classes in `app/Actions/Assets/`:

| File | Responsibility |
|---|---|
| `UpdateAssetStatusAction.php` | Change asset status |
| `AssignAssetAction.php` | Assign asset to a user |
| `UnassignAssetAction.php` | Remove asset assignment |
| `UpdateAssetLocationAction.php` | Move asset to new location |

## Required Schema (if database task)
N/A — Actions write to `assets` and `asset_history_logs`.

## Implementation Steps
1. Create the `app/Actions/Assets/` directory.
2. Implement `UpdateAssetStatusAction`:
   ```php
   <?php
   namespace App\Actions\Assets;

   use App\Models\Asset;
   use App\Models\AssetHistoryLog;
   use App\Models\User;
   use Illuminate\Http\Request;

   class UpdateAssetStatusAction
   {
       public function execute(Asset $asset, string $newStatus, int $lockVersion, User $actor, Request $request): void
       {
           $previousState = $asset->only(['status', 'lock_version']);

           $asset->updateLocked(['status' => $newStatus], $lockVersion);

           AssetHistoryLog::create([
               'asset_id'              => $asset->id,
               'performed_by_user_id'  => $actor->id,
               'action'                => 'status_changed',
               'previous_state'        => $previousState,
               'new_state'             => ['status' => $newStatus, 'lock_version' => $lockVersion + 1],
               'ip_address'            => $request->ip(),
               'user_agent'            => $request->userAgent(),
           ]);
       }
   }
   ```
3. Implement `AssignAssetAction`, `UnassignAssetAction`, `UpdateAssetLocationAction` following the same pattern.
4. Each action must accept the actor `User` and `Request` objects for audit trail.

## Acceptance Criteria
- All 4 action files exist under `app/Actions/Assets/`.
- Each action creates an `AssetHistoryLog` record on every call.
- Each action uses `Asset::updateLocked()` — not `Asset::update()`.
- An `OptimisticLockException` propagates up from action without being swallowed.
- `previous_state` in the log record reflects the state before the mutation.

## Validation Commands
```bash
# Verify action files exist
ls backend/app/Actions/Assets/

# Verify no direct ->update() calls (should grep nothing)
grep -n "->update(" backend/app/Actions/Assets/*.php

# Verify each action calls updateLocked
grep -l "updateLocked" backend/app/Actions/Assets/*.php

# Verify each action creates AssetHistoryLog
grep -l "AssetHistoryLog::create" backend/app/Actions/Assets/*.php
```
