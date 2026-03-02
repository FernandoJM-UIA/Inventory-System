# Task: Setup dio Networking + flutter_secure_storage for JWTs

## Objective
Add and configure `dio` as the HTTP client and `flutter_secure_storage` for secure JWT token storage in the Flutter application.

## Context
`dio` provides interceptors for automatic Bearer token injection and centralized error handling. `flutter_secure_storage` uses the platform's secure keychain (iOS Keychain, Android Keystore) to store the JWT token — never in `SharedPreferences`.

## Constraints
- Laravel version: 11 (backend)
- PostgreSQL version: 15+ (backend)
- Dockerized environment: yes (backend)
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: Tokens must never be stored in plain `SharedPreferences`
- Base URL must be configurable via a `const` or environment variable — not hardcoded inline

## Inputs
- Flutter project with Riverpod (existing)
- Running Laravel API at `http://localhost:8080` (Phase 04–05)

## Expected Output
- `dio` and `flutter_secure_storage` added to `pubspec.yaml`
- `ApiClient` class created at `lib/core/network/api_client.dart`
- `AuthInterceptor` automatically injects Bearer token from `flutter_secure_storage`
- `ApiClient` throws typed exceptions on 4xx/5xx responses

## Required Schema (if database task)
N/A

## Implementation Steps
1. Add dependencies to `pubspec.yaml`:
   ```yaml
   dependencies:
     dio: ^5.4.0
     flutter_secure_storage: ^9.2.2
   ```
2. Run:
   ```bash
   flutter pub get
   ```
3. Create `lib/core/network/api_client.dart`:
   ```dart
   import 'package:dio/dio.dart';
   import 'package:flutter_secure_storage/flutter_secure_storage.dart';

   const _baseUrl = 'http://10.0.2.2:8080/api'; // Android emulator; replace for device

   class ApiClient {
     static const _tokenKey = 'auth_token';
     final _storage = const FlutterSecureStorage();
     late final Dio _dio;

     ApiClient() {
       _dio = Dio(BaseOptions(
         baseUrl: _baseUrl,
         connectTimeout: const Duration(seconds: 10),
         receiveTimeout: const Duration(seconds: 30),
         headers: {'Accept': 'application/json'},
       ));
       _dio.interceptors.add(_AuthInterceptor(_storage, _dio));
     }

     Dio get dio => _dio;

     Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);
     Future<void> deleteToken() => _storage.delete(key: _tokenKey);
     Future<String?> getToken() => _storage.read(key: _tokenKey);
   }
   ```
4. Create `_AuthInterceptor` that reads token from storage and adds `Authorization: Bearer <token>` header.
5. Register `ApiClient` as a Riverpod provider.

## Acceptance Criteria
- `pubspec.yaml` contains `dio` and `flutter_secure_storage` dependencies.
- `lib/core/network/api_client.dart` exists.
- `flutter pub get` runs without errors.
- `flutter analyze` reports zero errors.
- Bearer token is read from `FlutterSecureStorage`, not `SharedPreferences`.
- ⚠ REQUIRES HUMAN CONFIRMATION: Is the base URL correct for both emulator and physical device testing?

## Validation Commands
```bash
# Verify dependencies added
grep -E "dio:|flutter_secure_storage:" pubspec.yaml

# Verify api_client.dart exists
ls lib/core/network/api_client.dart

# Verify no SharedPreferences token storage
grep -rn "SharedPreferences" lib/core/ --include="*.dart"

# Verify zero analyze errors
flutter analyze
```
