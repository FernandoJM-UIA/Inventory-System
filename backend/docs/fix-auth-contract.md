# Authentication Contract Fixes

This document details the changes made to the backend API to ensure compatibility with the Flutter mobile application.

## Changes Overview

### 1. Unified Login Response
The `POST /api/login` endpoint now returns a user object wrapped in `UserResource`. This ensures that the response structure is identical to `GET /api/auth/me`.

**New Response Structure:**
```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "token": "...",
    "user": {
      "id": "...",
      "full_name": "...",
      "effective_permissions": ["..."],
      "department": { ... },
      "manager": { ... }
    }
  }
}
```

### 2. Effective Permissions
All user resource responses now include an `effective_permissions` field. This is a flat array of unique permission codes that the user currently possesses, taking into account:
- Role-based permissions
- Direct permission overrides (Allow/Deny)
- Temporal constraints (`valid_from` and `valid_until`)

### 3. Logic Centralization
A `getEffectivePermissions()` method was added to the `User` model. This centralizes the calculation logic and allows the `UserResource` to be self-contained.

---

## Technical Details

### Files Modified
- `app/Models/User.php`: Added `getEffectivePermissions()` logic.
- `app/Http/Resources/UserResource.php`: Added `effective_permissions` mapping.
- `app/Http/Controllers/Api/AuthController.php`: Updated `login` to use `UserResource` and eager-load relations.

### Verification Performed
- Created `tests/Feature/AuthContractTest.php` to verify the new contract requirements.
- Ran full test suite (`php artisan test`) to ensure no regressions in existing RBAC or Asset logic.

### Test Results
```text
   PASS  Tests\Feature\AuthContractTest
  ✓ login response structure is unified with user resource
  ✓ auth me includes effective permissions
  ✓ permission logic denies override allows
  ✓ temporal permissions are respected

Tests: 4 passed (25 assertions)
```

---

## Commands Executed
```bash
# Verify Auth Contract
php artisan test tests/Feature/AuthContractTest.php

# Run Full Suite
php artisan test
```
