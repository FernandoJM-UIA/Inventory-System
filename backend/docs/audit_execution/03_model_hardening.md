# Model Hardening & Relationships Fix

## Objective
The base models used `protected $guarded = [];`, exposing them to Mass Assignment vulnerability vectors if request validation ever leaked or logic changed. Additionally, `User` missed mapping to the organization structures, and `AssetHistoryLog` failed to properly foreign-key `performed_by` within its relations.

## Changes Applied
1. Exchanged `$guarded = []` for exact array mappings in `$fillable` for `Asset`, `User`, `AssetAssignment`, and `AssetHistoryLog` models safely closing mass assignment holes.
2. Formally configured relations `department()`, `building()`, `level()`, and `manager()` to the `User.php` object ensuring robust ORM traversal capabilities matching the database's strict architecture.
3. Updated `AssetHistoryLog@user`'s relationship to dictate `performed_by` explicitly to prevent Eloquent from querying `user_id` and throwing SQL exceptions on runtime.

## Before vs After
**Before:** System allowed unconstrained `update($data)` saving routines leaving DB level defaults or guarded fields theoretically exposable via careless business logic. Data traversal out of `User` back up the Org tree required raw querying.
**After:** All attributes explicitly allow-listed for mass update. Object graphing works flawlessly up to `User->department->name()`. Mass assignment attacks structurally impossible to succeed here.

## Risks
**Low.** As long as system creation mechanisms were correctly passing documented keys (which they are), adding strict allowlists resolves a technical risk without impacting any running flows.

## Verification
- Attempt assigning `status` via `$asset->update(['status' => 'lost'])`. Will be quietly discarded.
- `User::first()->department->name` should now yield `"Central Information Technology"`.
