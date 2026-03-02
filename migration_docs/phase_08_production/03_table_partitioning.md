# Task: Validate Table Partitioning on asset_history_logs

## Objective
Evaluate and optionally implement PostgreSQL declarative table partitioning on `asset_history_logs` by `created_at` (RANGE partitioning, monthly), to ensure the table remains performant as it grows.

## Context
`asset_history_logs` is an append-only audit table. It grows unboundedly over time and is almost always queried by time range (e.g., "show history for last 30 days"). RANGE partitioning by `created_at` allows PostgreSQL to prune partitions and keeps query performance stable at scale.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+ (declarative partitioning fully supported)
- Dockerized environment: yes
- Must not modify unrelated tables: yes — only affects `asset_history_logs`
- Must not introduce breaking changes: Partitioning requires recreating the table — must be done BEFORE data exists, or via `pg_partman` extension migration
- ⚠ REQUIRES HUMAN CONFIRMATION: Is the `asset_history_logs` table currently empty (safe to recreate), or does it already have data (migration path required)?
- ⚠ REQUIRES HUMAN CONFIRMATION: Should this be implemented now, or deferred until data volume justifies it?

## Inputs
- `asset_history_logs` table (Phase 02 Task 06)
- PostgreSQL 15 (Phase 01)

## Expected Output
Either:
- **Option A (Greenfield):** `asset_history_logs` is a partitioned table with an initial partition for the current month.
- **Option B (Deferred):** This task is documented as "Not Yet Implemented — deferred until row count exceeds 1M". In this case, mark the task as ⚪ Not Started in the roadmap.

## Required Schema (if database task)
If Option A is chosen, the partitioned DDL:

```sql
CREATE TABLE asset_history_logs (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    asset_id uuid NOT NULL,
    performed_by_user_id uuid,
    action varchar(100) NOT NULL,
    previous_state jsonb,
    new_state jsonb NOT NULL,
    notes text,
    ip_address varchar(45),
    user_agent text,
    created_at timestamptz NOT NULL DEFAULT now()
) PARTITION BY RANGE (created_at);

-- Initial monthly partition
CREATE TABLE asset_history_logs_2026_03
    PARTITION OF asset_history_logs
    FOR VALUES FROM ('2026-03-01') TO ('2026-04-01');
```

## Implementation Steps
1. ⚠ WAIT FOR HUMAN CONFIRMATION on Option A vs Option B before proceeding.
2. If Option A: Write a Laravel migration that drops and recreates `asset_history_logs` as a partitioned table.
3. If Option A: Create a Laravel Artisan command `app:create-log-partition` that creates the next month's partition. Schedule it monthly in `routes/console.php`.
4. If Option B: Update task status to ⚪ Not Started in `00_MASTER_ROADMAP.md` with a note.

## Acceptance Criteria
- (Option A) `\d asset_history_logs` shows `Partition key: RANGE (created_at)`.
- (Option A) At least one child partition exists.
- (Option A) `INSERT INTO asset_history_logs ...` routes to the correct partition.
- (Option B) Task documented as deferred with explicit row volume threshold.

## Validation Commands
```sql
-- Verify partitioned table (Option A)
SELECT relname, relkind FROM pg_class WHERE relname LIKE 'asset_history_logs%';

-- Verify partition routing (Option A)
EXPLAIN INSERT INTO asset_history_logs (asset_id, action, new_state, created_at)
VALUES (gen_random_uuid(), 'test', '{}', now());
```
```bash
# Via Docker
docker compose exec postgres psql -U laravel -d inventory -c "SELECT relname, relkind FROM pg_class WHERE relname LIKE 'asset_history_logs%';"
```
