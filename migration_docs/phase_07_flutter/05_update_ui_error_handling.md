# Task: Update UI — API Error Handling + 409 Conflict Handling

## Objective
Update all Flutter UI screens to handle API errors (401, 403, 422, 500) and optimistic locking conflicts (409) with user-visible, non-crashing feedback.

## Context
Network interactions can fail in many ways. The UI must handle each failure gracefully:
- **401** — session expired → redirect to login
- **403** — permission denied → show error dialog
- **409** — concurrent modification conflict → show "refresh and retry" dialog
- **422** — validation error → show field-level error messages
- **500/network** — server error → show generic error message with retry

## Constraints
- Laravel version: 11 (backend)
- PostgreSQL version: 15+ (backend)
- Dockerized environment: yes (backend)
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: Error handling must not cause app crash or white screen
- HTTP 409 must be explicitly handled — it must NOT show the same UI as a generic 500 error

## Inputs
- `ApiException` with `statusCode` (Task 04)
- `AuthNotifier` for session logout on 401 (Task 03)
- All asset and user screens

## Expected Output
- Global error interceptor in `ApiClient` handles 401 by calling `authProvider.notifier.logout()`
- Asset update screens show a specific dialog on `ApiException(statusCode: 409)`
- Form screens show field-level 422 errors as inline text under inputs
- All error UI is tested manually

## Required Schema (if database task)
N/A

## Implementation Steps
1. In `ApiClient` interceptor, add response error handling:
   ```dart
   @override
   void onError(DioException err, ErrorInterceptorHandler handler) async {
     if (err.response?.statusCode == 401) {
       // Clear token and redirect to login
       await _storage.delete(key: _tokenKey);
       // Navigate to login (use ProviderContainer or global navigator key)
     }
     handler.next(err);
   }
   ```
2. In screens that call `updateStatus` or `assign`, wrap in try/catch and handle 409:
   ```dart
   } on ApiException catch (e) {
     if (e.statusCode == 409) {
       showDialog(context: context, builder: (_) => AlertDialog(
         title: const Text('Update Conflict'),
         content: const Text('This asset was modified by another user. Please refresh and try again.'),
         actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
       ));
     } else {
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
     }
   }
   ```
3. For 422 errors, parse `errors` field from response body and display per-field.

## Acceptance Criteria
- A 401 response automatically logs the user out and redirects to the login screen.
- A 409 response shows a dialog with "Update Conflict" title — not a generic error.
- A 422 response shows the server's field-level error messages below the relevant input fields.
- No uncaught exception or crash occurs on any 4xx or 5xx response.
- `flutter analyze` reports zero errors.

## Validation Commands
```bash
# Verify analyze clean
flutter analyze

# Manual tests (on emulator with API running):
# 1. Force 401: delete token, make API call → expect login redirect
# 2. Force 409: submit stale lock_version → expect conflict dialog
# 3. Force 422: submit empty required field → expect inline field error
```
