# Task: Refactor Repositories to Use REST API

## Objective
Replace all stub/local data implementations in Flutter repository classes with real API calls using `ApiClient` (dio), mapping API responses to domain entities.

## Context
Repositories are the data layer abstraction. After this task, all data flows through the real Laravel REST API. The domain layer (`Asset`, `User`) remains unchanged — only the data layer changes.

## Constraints
- Laravel version: 11 (backend)
- PostgreSQL version: 15+ (backend)
- Dockerized environment: yes (backend)
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: Repository interfaces (abstract classes) must not change signature
- Handle network errors as domain exceptions, not raw `DioException`

## Inputs
- `ApiClient` (Task 02)
- `AuthNotifier` (Task 03) — for access to current token state
- All Phase 05 API endpoints

## Expected Output
Implemented repository classes:

| Class | Interface | API Endpoints Used |
|---|---|---|
| `AssetRepositoryImpl` | `AssetRepository` | `GET /v1/assets`, `POST /v1/assets`, `PATCH /v1/assets/{id}/status`, etc. |
| `UserRepositoryImpl` | `UserRepository` | `GET /v1/users`, `POST /v1/users`, etc. |

## Required Schema (if database task)
N/A

## Implementation Steps
1. For each repository, replace `UnimplementedError` stub with API call:
   ```dart
   @override
   Future<List<Asset>> getAssets() async {
     final response = await _apiClient.dio.get('/v1/assets');
     final data = response.data['data'] as List;
     return data.map((json) => Asset.fromJson(json)).toList();
   }
   ```
2. Wrap all calls in try/catch:
   ```dart
   } on DioException catch (e) {
     throw ApiException(
       message: e.response?.data['message'] ?? 'Network error',
       statusCode: e.response?.statusCode,
     );
   }
   ```
3. Create `lib/core/exceptions/api_exception.dart` with `statusCode` and `message`.
4. Create `Asset.fromJson()` factory constructor mapped from `AssetResource` output.
5. Ensure Riverpod `assetProvider` is updated to use `AssetRepositoryImpl`.

## Acceptance Criteria
- `AssetRepositoryImpl.getAssets()` makes a GET request to `/api/v1/assets`.
- `AssetRepositoryImpl` does not read from `SharedPreferences`.
- A failed network request throws `ApiException`, not raw `DioException`.
- `flutter analyze` reports zero errors.
- Asset list screen successfully displays assets fetched from the real API.

## Validation Commands
```bash
# Verify no SharedPreferences in repository layer
grep -rn "SharedPreferences" lib/data/repositories/ --include="*.dart"

# Verify ApiException exists
ls lib/core/exceptions/api_exception.dart

# Verify DioException is caught (not leaked)
grep -rn "DioException" lib/data/repositories/ --include="*.dart"

# Verify analyze passes
flutter analyze

# Manual test: run app on emulator, navigate to asset list — assets from API must be visible
```
