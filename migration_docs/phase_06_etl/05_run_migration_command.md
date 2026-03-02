# Task: Run the ETL Migration Command

## Objective
Execute the `app:migrate-prototype-data` Artisan command against the production-like Docker environment and verify that all data from `legacy.json` has been successfully migrated to PostgreSQL.

## Context
This is the final execution step of Phase 06. It runs the full ETL pipeline and confirms all data is present and correct in the database before Phase 07 (Flutter integration) begins.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: Command is idempotent (Task 02 and 04)
- This task must be run AFTER all ETL implementation (Tasks 01–04) is complete.

## Inputs
- `backend/storage/app/legacy.json` (Task 01)
- `MigratePrototypeData` command (Task 02)
- `ParseReferencesAction` (Task 03)
- `InsertAssetsAction` (Task 04)

## Expected Output
- Command exits with code `0`
- `manufacturers`, `asset_models`, `locations`, `categories`, `assets`, and `asset_history_logs` tables all contain data
- Asset count in PostgreSQL matches total asset count in `legacy.json`

## Required Schema (if database task)
N/A

## Implementation Steps
1. Verify the environment is ready:
   ```bash
   docker compose ps
   docker compose exec app php artisan migrate:status
   ```
2. Run the ETL command:
   ```bash
   docker compose exec app php artisan app:migrate-prototype-data
   ```
3. If the command fails, read the error, reference the relevant spec file (Task 03 or 04), and remediate.
4. Verify data was inserted.

## Acceptance Criteria
- Command exits with `0`.
- `assets` row count matches the number of asset records in `legacy.json`.
- `asset_history_logs` row count equals asset count (one log per asset with `action = 'etl_migrated'`).
- `manufacturers` and `asset_models` tables contain non-zero rows.
- No `asset_tag` duplicates exist in `assets`.

## Validation Commands
```bash
# Run ETL
docker compose exec app php artisan app:migrate-prototype-data

# Count assets (compare to JSON)
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM assets;"
python3 -c "import json; d=json.load(open('backend/storage/app/legacy.json')); print(len(d.get('assets',[])))"

# Verify no duplicate asset_tags
docker compose exec postgres psql -U laravel -d inventory -c "SELECT asset_tag, count(*) FROM assets GROUP BY asset_tag HAVING count(*) > 1;"

# Verify ETL history
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM asset_history_logs WHERE action='etl_migrated';"
```
