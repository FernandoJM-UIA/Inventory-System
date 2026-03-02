# Task: Test Critical API Paths via Postman/Bruno

## Objective
Execute a defined set of critical API test scenarios against the running Docker environment, verifying correct responses including HTTP 200, 401, 403, 409, and 422 status codes.

## Context
Structural testing proves that authentication, authorization, validation, and optimistic locking all function correctly end-to-end before Flutter integration begins. This task is the acceptance gate for Phase 05.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: Test data should be created and torn down within this task.
- Must not introduce breaking changes: Tests are read/write against test fixtures only.
- Tests must be executable via Bruno CLI or Postman CLI (not just GUI).

## Inputs
- All Phase 05 work complete (Tasks 01–04)
- Superadmin user seeded (Phase 02 Task 08)
- All containers running

## Expected Output
- All test scenarios pass with expected HTTP status codes
- A `bruno/` or `postman/` collection file committed to the repository at `tests/api/`

## Required Schema (if database task)
N/A

## Test Scenarios

| # | Scenario | Method | URI | Expected Status |
|---|---|---|---|---|
| T01 | Login with valid credentials | POST | `/api/auth/login` | 200 |
| T02 | Login with invalid credentials | POST | `/api/auth/login` | 401 |
| T03 | Access protected route without token | GET | `/api/v1/assets` | 401 |
| T04 | Access protected route with valid token | GET | `/api/v1/assets` | 200 |
| T05 | Create asset (authorized) | POST | `/api/v1/assets` | 201 |
| T06 | Create asset with missing fields | POST | `/api/v1/assets` | 422 |
| T07 | Update asset status with correct lock_version | PATCH | `/api/v1/assets/{id}/status` | 200 |
| T08 | Update asset status with stale lock_version | PATCH | `/api/v1/assets/{id}/status` | 409 |
| T09 | Access endpoint without permission | POST | `/api/v1/users` (as non-admin) | 403 |
| T10 | Logout | POST | `/api/auth/logout` | 200 |
| T11 | Use token after logout | GET | `/api/v1/assets` | 401 |

## Implementation Steps
1. Create test collection directory:
   ```bash
   mkdir -p backend/tests/api
   ```
2. Create a Bruno collection file `backend/tests/api/inventory_api.bru` or Postman JSON collection.
3. ⚠ REQUIRES HUMAN CONFIRMATION: Which API testing tool is preferred — Bruno or Postman? This affects collection format.
4. Execute scenarios T01–T11 in order.
5. Record actual responses in a test report file: `backend/tests/api/test_report.md`.

## Acceptance Criteria
- All 11 test scenarios return the expected HTTP status code.
- T08 (stale lock_version) returns exactly HTTP 409.
- T11 (use revoked token) returns exactly HTTP 401.
- `test_report.md` documents all results with timestamps.

## Validation Commands
```bash
# Run Bruno CLI (if Bruno is chosen)
bru run backend/tests/api/ --env local

# Or run via curl for T01 (quick smoke test)
curl -s -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"superadmin@example.com","password":"change_me_immediately"}' | python3 -m json.tool

# Test T08 (409 conflict)
TOKEN=$(curl -s -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"superadmin@example.com","password":"change_me_immediately"}' | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])")
ASSET_ID="<paste asset uuid here>"
curl -s -o /dev/null -w "%{http_code}" -X PATCH http://localhost:8080/api/v1/assets/$ASSET_ID/status \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status":"retired","lock_version":9999}'
```
