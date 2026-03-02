# Task: Implement Riverpod Auth Provider for Login State

## Objective
Create a Riverpod `AuthNotifier` provider that manages authentication state (loggedIn/loggedOut), interacts with the `POST /api/auth/login` and `POST /api/auth/logout` API endpoints, and stores/clears the JWT token via `ApiClient`.

## Context
All screens must react to auth state. Using a `StateNotifier` (or `AsyncNotifier` in Riverpod v2) ensures the auth state is a single source of truth. The login screen reads from this provider and navigates on success.

## Constraints
- Laravel version: 11 (backend)
- PostgreSQL version: 15+ (backend)
- Dockerized environment: yes (backend)
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A
- Use Riverpod 2.x (`AsyncNotifier` pattern)
- Token must be persisted to `flutter_secure_storage` via `ApiClient.saveToken()` — not in memory only

## Inputs
- `ApiClient` (Task 02)
- `POST /api/auth/login` API endpoint (Phase 04 Task 02)
- `POST /api/auth/logout` API endpoint (Phase 04 Task 02)

## Expected Output
- `lib/features/auth/providers/auth_provider.dart` with `authProvider` and `AuthNotifier`
- `AuthState` sealed class with `AuthStateAuthenticated`, `AuthStateUnauthenticated`, `AuthStateLoading`, `AuthStateError`
- Login screen uses `ref.read(authProvider.notifier).login(email, password)`
- On successful login, app navigates to dashboard

## Required Schema (if database task)
N/A

## Implementation Steps
1. Define `AuthState` sealed class:
   ```dart
   sealed class AuthState { const AuthState(); }
   class AuthStateLoading extends AuthState { const AuthStateLoading(); }
   class AuthStateUnauthenticated extends AuthState { const AuthStateUnauthenticated(); }
   class AuthStateAuthenticated extends AuthState {
     const AuthStateAuthenticated({required this.user});
     final Map<String, dynamic> user;
   }
   class AuthStateError extends AuthState {
     const AuthStateError({required this.message});
     final String message;
   }
   ```
2. Create `AuthNotifier extends Notifier<AuthState>`:
   - `login(email, password)`: POST to `/api/auth/login`, save token, emit `AuthStateAuthenticated`
   - `logout()`: POST to `/api/auth/logout`, delete token, emit `AuthStateUnauthenticated`
   - `checkSession()`: read token from storage — if present, emit `AuthStateAuthenticated`; else emit `AuthStateUnauthenticated`
3. Call `checkSession()` in `build()`.
4. Wire login screen to use `ref.watch(authProvider)` and navigate on `AuthStateAuthenticated`.

## Acceptance Criteria
- `authProvider` is a Riverpod `NotifierProvider`.
- `login()` stores the token via `ApiClient.saveToken()`.
- `logout()` deletes the token via `ApiClient.deleteToken()`.
- Incorrect credentials result in `AuthStateError` with the server's error message.
- App navigates to dashboard when `AuthStateAuthenticated` is emitted.
- `flutter analyze` reports zero errors.

## Validation Commands
```bash
# Verify auth provider exists
ls lib/features/auth/providers/auth_provider.dart

# Verify token storage via ApiClient (not SharedPreferences)
grep -n "SharedPreferences" lib/features/auth/ --include="*.dart" -r

# Verify analyze clean
flutter analyze

# Manual test: login with valid credentials on emulator and verify navigation to dashboard
```
