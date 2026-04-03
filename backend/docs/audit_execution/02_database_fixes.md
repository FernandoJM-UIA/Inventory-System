# Database Fixes

## Objective
The assignment object required a `return_deadline` per domain contract that was entirely missing from the migration files and tables. Additionally, `note` was left to its original schema column instead of renamed, adhering strictly to the `DO NOT rename "note" column` requirement. 

## Changes Applied
1. Created `2026_04_03_162207_add_return_deadline_to_asset_assignments_table.php` migration file.
2. Executed `php artisan migrate` within the container, injecting `return_deadline` as a standard `timestampTz()` and fully rollback compatible.
3. Updated `AssignAssetRequest.php` to securely whitelist `'return_deadline' => 'nullable|date'` inbound from API.

## Before vs After
**Before:** System blindly stored notes but did not have the capability for assignment lifespan deadlines.
**After:** Assignments support explicit SLA deadlines while honoring the strict requirement to not manipulate pre-existing standard column structures (like `note`).

## Risks
**Low.** The migration is purely additive, completely compatible with existing un-truncated rows, and validated smoothly by FormRequests. 

## Verification
- Connect to DB `psql ...` and `\d asset_assignments`. See `return_deadline (timestamp with time zone)`.
- Use the API to hit `/api/assets/{asset_id}/assign` appending `"return_deadline": "2026-10-31"` verifying a 200 payload.
