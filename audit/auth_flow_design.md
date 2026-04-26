# Mobile Authentication & Session Lifecycle Design

**Project:** Inventory & Asset Management System (IAMS)  
**Security Standard:** OAuth2 Bearer (Laravel Sanctum)  

This document defines the end-to-end authentication flow for the Flutter application, ensuring secure token management and real-time RBAC synchronization.

---

## 🛰️ 1. AUTHENTICATION WORKFLOW (Sequence)

```mermaid
sequenceDiagram
    participant App as Flutter App
    participant Storage as Secure Storage
    participant API as Laravel API (Sanctum)
    participant AuthC as AuthController

    Note over App, API: 1. LOGIN PHASE
    App->>API: POST /api/login (email, password)
    API-->>App: 200 OK { "token": "...", "user": {...} }
    
    Note over App, Storage: 2. PERSISTENCE PHASE
    App->>Storage: Store JWT in Keychain/Keystore
    
    Note over App, API: 3. SESSION HYDRATION (Bootstrap)
    App->>API: GET /api/auth/me (with Bearer Token)
    API-->>App: 200 OK { "id": "...", "effective_permissions": ["asset.view", ...], ... }
    
    Note over App, AuthC: 4. STATE HYDRATION
    App->>AuthC: Load User + Permissions into Riverpod state
    AuthC-->>App: AuthAuthenticated State
```

---

## 🔒 2. SECURE STORAGE SPECIFICATION

Tokens MUST NEVER be stored in `shared_preferences` (which are stored in plain text on the device).

*   **Implementation:** Use `flutter_secure_storage`.
*   **iOS:** Stored in the **Keychain**.
*   **Android:** Stored in **EncryptedSharedPreferences** using the Keystore.

---

## 🌊 3. SESSION INITIALIZATION (Bootstrap)

When the app launches, it must check for an existing session before showing the UI.

1.  **Check Storage:** Try to read `jwt_token`.
2.  **No Token?** Show `LoginScreen`.
3.  **Token Found?** Immediately call `GET /api/auth/me`.
    - **If Success:** Load user data and permissions, then navigate to `DashboardScreen`.
    - **If 401 (Invalid/Expired):** Clear storage and show `LoginScreen`.

---

## 🔑 4. RBAC & PERMISSION STORAGE

The backend's `effective_permissions` is the authoritative list of what the user can do right now, after combining roles + direct overrides + denial rules + temporal constraints.

### Mobile Session State Object
```dart
class SessionState {
  final User? profile;
  final Set<String> permissions; // e.g. {"asset.create", "user.view"}
  final bool isAuthenticated;
  
  bool can(String permissionCode) => permissions.contains(permissionCode);
}
```

---

## 🚪 5. LOGOUT & INVALIDATION

1.  **Manual Logout:**
    - Call `POST /api/auth/logout` (Invalidates token on backend).
    - Clear `flutter_secure_storage`.
    - Reset `authControllerProvider` to `AuthInitial`.
    
2.  **Global 401 Interceptor:**
    - If any API call returns `401 Unauthorized`, the interceptor triggers the `logout()` function in the `authControllerProvider` automatically.
    - Prevents "Zombie Sessions" where the UI thinks it's logged in but the backend rejects all requests.
