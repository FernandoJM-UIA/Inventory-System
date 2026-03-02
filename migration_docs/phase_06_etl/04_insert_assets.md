# Task: Insert Assets — Map Static Columns + JSONB Metadata

## Objective
Implement the asset insertion step of the ETL pipeline: map known JSON fields to explicit `assets` table columns, and dump all unmapped fields into the `metadata` JSONB column.

## Context
The prototype JSON likely contains fields that map directly to `assets` columns (e.g., name, serial number, status) and fields that do not (custom attributes, notes, etc.). Known fields go to explicit columns; everything else is preserved in `metadata` for future review.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: only writes to `assets` and `asset_history_logs`
- Must not introduce breaking changes: use `updateOrCreate` keyed by `asset_tag` for idempotency
- `lock_version` must be set to `0` on all ETL-inserted assets
- Every inserted asset must generate one `asset_history_logs` record with `action = 'etl_migrated'`
- ⚠ REQUIRES HUMAN CONFIRMATION: Exact JSON field names must be confirmed before column mapping is finalized.

## Inputs
- Parsed reference maps from Task 03 (manufacturer, model, location, category UUID maps)
- `legacy.json` asset records
- `assets` table (Phase 02 Task 05)
- `asset_history_logs` table (Phase 02 Task 06)

## Expected Output
- Every asset record from `legacy.json` exists in `assets` table
- Unmapped fields stored in `metadata` JSONB column
- One `asset_history_logs` record per asset with `action = 'etl_migrated'`

## Required Schema (if database task)

### Known field mapping (⚠ REQUIRES HUMAN CONFIRMATION — field names are assumed):

| JSON Field | PostgreSQL Column |
|---|---|
| `name` | `assets.name` |
| `asset_tag` | `assets.asset_tag` |
| `serial_number` | `assets.serial_number` |
| `status` | `assets.status` (must be mapped to ENUM value) |
| `purchase_date` | `assets.purchase_date` |
| `manufacturer` | (resolved via manufacturerMap → `asset_model_id`) |
| `model` | (resolved via modelMap → `asset_model_id`) |
| `location` | (resolved via locationMap → `location_id`) |
| Everything else | `assets.metadata` (JSONB) |

## Implementation Steps
1. Create `app/ETL/InsertAssetsAction.php`:
   ```php
   public function execute(array $data, array $maps): void
   {
       $knownFields = ['name', 'asset_tag', 'serial_number', 'status', 'purchase_date', 'manufacturer', 'model', 'location'];
       $systemUser  = \App\Models\User::whereHas('roles', fn($q) => $q->where('name','superadmin'))->firstOrFail();

       foreach ($data['assets'] as $item) {
           $metadata = array_diff_key($item, array_flip($knownFields));

           $asset = \App\Models\Asset::updateOrCreate(
               ['asset_tag' => $item['asset_tag']],
               [
                   'name'             => $item['name'],
                   'serial_number'    => $item['serial_number'] ?? null,
                   'status'           => $this->mapStatus($item['status'] ?? 'available'),
                   'asset_model_id'   => $maps['modelMap'][$item['model']] ?? null,
                   'location_id'      => $maps['locationMap'][$item['location']] ?? null,
                   'purchase_date'    => $item['purchase_date'] ?? null,
                   'metadata'         => $metadata,
                   'lock_version'     => 0,
                   'created_by_user_id' => $systemUser->id,
               ]
           );

           \App\Models\AssetHistoryLog::create([
               'asset_id'             => $asset->id,
               'performed_by_user_id' => $systemUser->id,
               'action'               => 'etl_migrated',
               'previous_state'       => null,
               'new_state'            => $item,
           ]);
       }
   }
   ```
2. Implement `mapStatus()` helper to convert prototype status strings to ENUM values, defaulting to `available`.

## Acceptance Criteria
- Asset count in `assets` table matches unique `asset_tag` count in `legacy.json`.
- Every asset has `lock_version = 0`.
- `asset_history_logs` count equals asset count with `action = 'etl_migrated'`.
- Running ETL twice does NOT increase `assets` row count (idempotent).
- No asset has a NULL `metadata` — even empty objects should store `{}`.

## Validation Commands
```bash
# Count assets
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM assets;"

# Verify lock_version is 0 on all ETL assets
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM assets WHERE lock_version != 0;"

# Verify ETL history logs
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM asset_history_logs WHERE action='etl_migrated';"

# Verify no null metadata
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM assets WHERE metadata IS NULL;"
```
