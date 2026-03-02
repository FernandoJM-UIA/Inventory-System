# Task: Remove shared_preferences JSON Persistence Logic

## Objective
Remove all `shared_preferences`-based JSON data persistence from the Flutter application, replacing it with stub network calls that will be implemented in subsequent tasks.

## Context
The Flutter prototype used `shared_preferences` to store JSON data locally. This must be removed before network repositories are added to avoid conflicting data sources and stale local data being served alongside live API data.

## Constraints
- Laravel version: 11 (backend only, referenced for API compatibility)
- PostgreSQL version: 15+ (backend only)
- Dockerized environment: yes (backend)
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: App must compile and run (possibly with empty states) after this task
- Do NOT remove `shared_preferences` from `pubspec.yaml` until confirmed it's fully unused (it may still be used for non-asset data like auth token storage — ⚠ REQUIRES HUMAN CONFIRMATION)

## Inputs
- Flutter project codebase
- ⚠ REQUIRES HUMAN CONFIRMATION: List of all files in the Flutter project that import or use `shared_preferences` for asset/inventory data

## Expected Output
- No `SharedPreferences` calls related to asset data remain in the codebase
- Repository classes return empty lists or throw `UnimplementedError` where network calls will go
- App compiles and runs without runtime errors

## Required Schema (if database task)
N/A

## Implementation Steps
1. Identify all usages:
   ```bash
   grep -rn "shared_preferences\|SharedPreferences" lib/ --include="*.dart"
   ```
2. For each repository method that reads/writes asset JSON to `SharedPreferences`, replace with:
   ```dart
   @override
   Future<List<Asset>> getAssets() async {
     throw UnimplementedError('getAssets: pending API implementation');
   }
   ```
3. Verify app compiles:
   ```bash
   flutter analyze
   flutter build apk --debug
   ```

## Acceptance Criteria
- `grep -rn "SharedPreferences" lib/` returns zero results related to asset data access.
- `flutter analyze` reports zero errors.
- App launches without crashing on the asset list screen (empty state is acceptable).

## Validation Commands
```bash
# Verify no SharedPreferences in repo layer
grep -rn "SharedPreferences" lib/data/repositories/ --include="*.dart"

# Verify zero analyze errors
flutter analyze

# Verify debug build succeeds
flutter build apk --debug 2>&1 | tail -5
```
