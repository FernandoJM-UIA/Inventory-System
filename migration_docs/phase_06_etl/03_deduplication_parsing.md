# Task: Implement Deduplication and Parsing Logic

## Objective
Implement the ETL parsing pipeline that extracts Manufacturers, Asset Models, Categories, and Locations from the prototype JSON and inserts them into PostgreSQL with deduplication.

## Context
The prototype JSON likely contains repeated manufacturer names, model names, and location strings as plain text. This step normalizes them into relational records before assets are inserted. Deduplication is critical — inserting the same manufacturer twice would break unique constraints.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: only writes `manufacturers`, `asset_models`, `categories`, `locations`
- Must not introduce breaking changes: use `firstOrCreate` only — never bare `create()`
- ⚠ REQUIRES HUMAN CONFIRMATION: What is the exact JSON structure of `prototype.json`? Field names for manufacturer, model, location, category must be confirmed before this task can be completed.

## Inputs
- `backend/storage/app/legacy.json` (Task 01)
- `MigratePrototypeData` command (Task 02)
- `manufacturers`, `asset_models`, `categories`, `locations` tables (Phase 02)

## Expected Output
- All unique manufacturers from JSON exist in `manufacturers` table
- All unique asset models from JSON exist in `asset_models` table with correct `manufacturer_id`
- All unique location strings from JSON exist in `locations` table
- All unique category strings from JSON exist in `categories` table
- A UUID-keyed lookup map returned for use in asset insertion (Task 04)

## Required Schema (if database task)
N/A — Inserts into tables defined in Phase 02.

## Implementation Steps
1. Create `app/ETL/ParseReferencesAction.php`:
   ```php
   <?php
   namespace App\ETL;

   use App\Models\{Manufacturer, AssetModel, Location, Category};

   class ParseReferencesAction
   {
       public function execute(array $data): array
       {
           $manufacturerMap = [];
           $modelMap        = [];
           $locationMap     = [];
           $categoryMap     = [];

           foreach ($data['assets'] as $item) {
               // ⚠ REQUIRES HUMAN CONFIRMATION: Adjust field names to match actual prototype.json structure
               $mfr = Manufacturer::firstOrCreate(['name' => $item['manufacturer']]);
               $manufacturerMap[$item['manufacturer']] = $mfr->id;

               $model = AssetModel::firstOrCreate(
                   ['name' => $item['model'], 'manufacturer_id' => $mfr->id],
               );
               $modelMap[$item['model']] = $model->id;

               $loc = Location::firstOrCreate(['name' => $item['location']]);
               $locationMap[$item['location']] = $loc->id;

               $cat = Category::firstOrCreate(['name' => $item['category'], 'slug' => \Str::slug($item['category'])]);
               $categoryMap[$item['category']] = $cat->id;
           }

           return compact('manufacturerMap', 'modelMap', 'locationMap', 'categoryMap');
       }
   }
   ```
2. Call this action from `MigratePrototypeData::handle()`.

## Acceptance Criteria
- After running, `SELECT count(*) FROM manufacturers` reflects the number of unique manufacturers in the JSON.
- After running, `SELECT count(*) FROM asset_models` reflects the number of unique models.
- Running the command twice does NOT increase row counts (idempotent).
- No duplicate `name` entries in `manufacturers` (UNIQUE constraint not violated).

## Validation Commands
```bash
# Count manufacturers after ETL
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM manufacturers;"

# Count asset_models after ETL
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM asset_models;"

# Idempotency check: run twice, count should be same
docker compose exec app php artisan app:migrate-prototype-data
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM manufacturers;"
```
