# Task: Place prototype.json in storage/app/legacy.json

## Objective
Copy the original JSON prototype data file into the Laravel storage directory at the exact path `storage/app/legacy.json`.

## Context
The ETL command reads the prototype data from a fixed, known path. Placing it in `storage/app/` keeps it within Laravel's managed storage directory and out of the web root.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A
- The file must be named exactly `legacy.json` — the ETL command hardcodes this path.
- Do NOT expose this file via any public-facing route.

## Inputs
- `prototype.json` — the original JSON data file from the prototype application
- ⚠ REQUIRES HUMAN CONFIRMATION: What is the current location of `prototype.json`?

## Expected Output
- File exists at `backend/storage/app/legacy.json`
- File is valid JSON (parseable by PHP `json_decode()`)
- File is readable by the `www-data` user inside the Docker container

## Required Schema (if database task)
N/A

## Implementation Steps
1. Copy the prototype JSON file into the container's storage directory:
   ```bash
   cp /path/to/prototype.json backend/storage/app/legacy.json
   ```
2. Verify the file is valid JSON:
   ```bash
   python3 -m json.tool backend/storage/app/legacy.json > /dev/null && echo "Valid JSON" || echo "INVALID JSON"
   ```
3. Fix file permissions so `www-data` can read it:
   ```bash
   docker compose exec app chown www-data:www-data storage/app/legacy.json
   ```

## Acceptance Criteria
- `backend/storage/app/legacy.json` exists.
- The file is valid, parseable JSON.
- `docker compose exec app php artisan tinker --execute="echo file_exists(storage_path('app/legacy.json')) ? 'OK' : 'MISSING';"` prints `OK`.

## Validation Commands
```bash
# Verify file exists
ls -la backend/storage/app/legacy.json

# Verify valid JSON
python3 -m json.tool backend/storage/app/legacy.json > /dev/null && echo "Valid JSON"

# Verify Laravel can access it
docker compose exec app php artisan tinker --execute="echo file_exists(storage_path('app/legacy.json')) ? 'OK' : 'MISSING';"
```
