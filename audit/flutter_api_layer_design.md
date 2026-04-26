# Flutter Integration: API Layer Architecture

**Framework:** Flutter (Clean Architecture)  
**Networking:** `dio` (v5.0+)  
**State Management:** `riverpod`  

This document defines the structural blueprint for the mobile integration layer.

---

## 📂 1. DIRECTORY STRUCTURE

```text
lib/
  core/
    api/
      api_client.dart       # Main Dio instance + Interceptors
      auth_api.dart         # Login/Session endpoints
      asset_api.dart        # Asset CRUD + History
      user_api.dart         # User management + Assignments
      permission_api.dart   # RBAC & Overrides
    storage/
      token_storage.dart    # FlutterSecureStorage persistence
  features/
    assets/                 # Domain + Data + Presentation
    users/
    auth/
    assignments/
```

---

## 🛠️ 2. API CLIENT (Dio Configuration)

### 2.1 Specification
*   **Base URL:** Configurable via `--dart-define` for Prod/Staging.
*   **Timeouts:** Connect (10s), Receive (15s).
*   **Interceptors:**
    1.  `AuthInterceptor`: Injects `Authorization: Bearer {token}` into headers.
    2.  `UnifiedResponseInterceptor`: Unwraps the backend `{ "success": true, "data": ... }` envelope into the raw data.
    3.  `GlobalErrorInterceptor`: Handles `401 Unauthorized` by triggering a logout event in the Auth State.

### 2.2 Token Storage
```dart
// lib/core/storage/token_storage.dart
class TokenStorage {
  final _storage = const FlutterSecureStorage();
  
  Future<void> saveToken(String token) => _storage.write(key: 'jwt_token', value: token);
  Future<String?> getToken() => _storage.read(key: 'jwt_token');
  Future<void> deleteToken() => _storage.delete(key: 'jwt_token');
}
```

---

## 📡 3. EXAMPLE METHODS (INTERFACE DESIGN)

### 3.1 Auth API
```dart
// Mock interface for AuthAPI
Future<AuthResponse> login(String email, String password);
Future<UserModel> getCurrentUser(); // GET /api/auth/me
```

### 3.2 Asset API
```dart
// Mock interface for AssetAPI
Future<List<AssetModel>> getAssets({int page, String? search});
Future<AssetModel> changeStatus({
  required String assetUuid,
  required String status,
  String? userId, // Required if status == 'assigned'
});
```

### 3.3 User & Assignment API
```dart
// Mock interface for UserAPI
Future<List<AssignmentModel>> getAssignments(String userUuid);
Future<void> assignAsset({
  required String assetUuid,
  required String userUuid,
  DateTime? deadline,
});
```

---

## 🛰️ 4. INTERCEPTOR LOGIC (Pseudocode)

### Auth Interceptor
```dart
onRequest(options) async {
  final token = await storage.getToken();
  if (token != null) {
    options.headers['Authorization'] = 'Bearer $token';
  }
}
```

### Error / 401 Interceptor
```dart
onError(err) {
  if (err.response?.statusCode == 401) {
    // Dispatch Global Logout Event
    ref.read(authControllerProvider.notifier).logout();
  }
}
```

---

## ✅ INTEGRATION CHECKLIST

1.  [ ] **Add Dependencies:** Add `dio`, `flutter_secure_storage`, and `json_annotation` to `pubspec.yaml`.
2.  [ ] **Environment Config:** Use a `config.dart` to manage the API Base URL.
3.  [ ] **JSON Mapping:** Ensure all `FeatureModel` classes implement `fromJson`.
4.  [ ] **Provider Registration:** Register `apiClientProvider` as a `Provider` (Singleton) in Riverpod.
