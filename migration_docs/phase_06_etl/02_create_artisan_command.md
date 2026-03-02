# Task: Create Artisan Command MigratePrototypeData

## Objective
Create a Laravel Artisan command `app:migrate-prototype-data` that reads `storage/app/legacy.json`, parses it, and orchestrates the ETL pipeline.

## Context
The command is the entry point for the ETL process. It reads the source JSON, dispatches parsing and deduplication logic, and reports progress. It must be idempotent — safe to run multiple times without creating duplicate data.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: Must use `firstOrCreate` for all inserts
- Command must be wrapped in a database transaction — if any step fails, the entire run is rolled back
- Command must output progress to STDOUT for visibility

## Inputs
- `backend/storage/app/legacy.json` (Task 01)
- All Phase 02 database tables

## Expected Output
- `app/Console/Commands/MigratePrototypeData.php` created
- Command registered in Laravel's artisan command list
- Command exits with code `0` on success, `1` on failure

## Required Schema (if database task)
N/A

## Implementation Steps
1. Generate command:
   ```bash
   docker compose exec app php artisan make:command MigratePrototypeData
   ```
2. Set signature: `protected $signature = 'app:migrate-prototype-data';`
3. Set description: `protected $description = 'ETL: Migrate prototype JSON data into PostgreSQL';`
4. In `handle()`:
   ```php
   public function handle(): int
   {
       $path = storage_path('app/legacy.json');

       if (!file_exists($path)) {
           $this->error("File not found: {$path}");
           return self::FAILURE;
       }

       $data = json_decode(file_get_contents($path), true);

       if (json_last_error() !== JSON_ERROR_NONE) {
           $this->error('Invalid JSON: ' . json_last_error_msg());
           return self::FAILURE;
       }

       DB::transaction(function () use ($data) {
           $this->info('Starting ETL migration...');
           // Delegate to sub-pipeline steps (Tasks 03 and 04)
           $this->call('app:etl-parse-references', ['data' => $data]);
           $this->call('app:etl-insert-assets', ['data' => $data]);
           $this->info('ETL migration complete.');
       });

       return self::SUCCESS;
   }
   ```
5. Verify command is listed:
   ```bash
   docker compose exec app php artisan list | grep "migrate-prototype"
   ```

## Acceptance Criteria
- `app/Console/Commands/MigratePrototypeData.php` exists.
- Command appears in `php artisan list`.
- Command exits with code `0` when `legacy.json` is valid.
- Command exits with code `1` when `legacy.json` is missing or invalid.
- Entire ETL is wrapped in a single `DB::transaction()`.

## Validation Commands
```bash
# Verify command file exists
ls backend/app/Console/Commands/MigratePrototypeData.php

# Verify command is registered
docker compose exec app php artisan list | grep "migrate-prototype"

# Test failure on missing file (temporarily rename)
docker compose exec app mv storage/app/legacy.json storage/app/legacy.json.bak
docker compose exec app php artisan app:migrate-prototype-data; echo "Exit: $?"
docker compose exec app mv storage/app/legacy.json.bak storage/app/legacy.json
```
