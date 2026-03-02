# Task: Setup Queue Workers for Audit Logging

## Objective
Move `AssetHistoryLog` creation from synchronous in-request execution to asynchronous background queue jobs, preventing audit log writes from adding latency to API responses.

## Context
Currently, Action classes write `AssetHistoryLog` records synchronously. Under high load, this adds database write latency to every API response. Moving audit logging to a queue decouples it from the request lifetime, using Redis as the queue driver.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes (Redis queue worker in Docker)
- Must not modify unrelated tables: yes
- Must not introduce breaking changes: If queue fails, the audit log may be delayed but the main transaction must not be affected
- Queue driver: `redis`
- Queue name: `audit-logs`
- ⚠ REQUIRES HUMAN CONFIRMATION: Should failed audit log jobs be silently retried, or should they trigger an alert?

## Inputs
- Redis container (Phase 01)
- Action classes (Phase 03 Task 04)
- `AssetHistoryLog` model (Phase 03 Task 01)

## Expected Output
- `app/Jobs/CreateAuditLogJob.php` created
- `QUEUE_CONNECTION=redis` set in `.env`
- `docker-compose.yml` has a `queue-worker` service
- Action classes dispatch `CreateAuditLogJob` instead of creating logs synchronously

## Required Schema (if database task)
N/A

## Implementation Steps
1. Set in `backend/.env`:
   ```
   QUEUE_CONNECTION=redis
   ```
2. Generate job:
   ```bash
   docker compose exec app php artisan make:job CreateAuditLogJob
   ```
3. Implement job:
   ```php
   class CreateAuditLogJob implements ShouldQueue
   {
       use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

       public int $tries = 3;
       public int $backoff = 5;

       public function __construct(
           public readonly string $assetId,
           public readonly ?string $performedByUserId,
           public readonly string $action,
           public readonly ?array $previousState,
           public readonly array $newState,
           public readonly ?string $ipAddress = null,
           public readonly ?string $userAgent = null,
       ) {}

       public function handle(): void
       {
           AssetHistoryLog::create([
               'asset_id'             => $this->assetId,
               'performed_by_user_id' => $this->performedByUserId,
               'action'               => $this->action,
               'previous_state'       => $this->previousState,
               'new_state'            => $this->newState,
               'ip_address'           => $this->ipAddress,
               'user_agent'           => $this->userAgent,
           ]);
       }
   }
   ```
4. Replace `AssetHistoryLog::create()` in Action classes with:
   ```php
   CreateAuditLogJob::dispatch(...)->onQueue('audit-logs');
   ```
5. Add `queue-worker` service to `docker-compose.yml`:
   ```yaml
   queue-worker:
     build:
       context: .
       dockerfile: Dockerfile
     command: php artisan queue:work redis --queue=audit-logs --tries=3 --sleep=3
     volumes:
       - ./backend:/var/www
     depends_on:
       - redis
       - postgres
   ```

## Acceptance Criteria
- `QUEUE_CONNECTION=redis` is set in `.env`.
- `CreateAuditLogJob` class exists.
- Action classes dispatch `CreateAuditLogJob` — no direct `AssetHistoryLog::create()` calls remain in actions.
- `queue-worker` service starts and processes jobs without error.
- After dispatching an asset status update, the audit log record appears in `asset_history_logs` within 5 seconds.

## Validation Commands
```bash
# Verify QUEUE_CONNECTION
grep "QUEUE_CONNECTION=redis" backend/.env

# Verify job file
ls backend/app/Jobs/CreateAuditLogJob.php

# Verify no direct AssetHistoryLog::create in action files
grep -rn "AssetHistoryLog::create" backend/app/Actions/ && echo "ERROR: direct create found" || echo "OK"

# Start queue worker and check it processes jobs
docker compose up -d queue-worker
docker compose logs queue-worker --tail=20

# Trigger an asset status update and verify log appears within 5 seconds
docker compose exec postgres psql -U laravel -d inventory -c "SELECT count(*) FROM asset_history_logs ORDER BY created_at DESC LIMIT 1;"
```
