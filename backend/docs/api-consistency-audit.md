# API Consistency & RBAC Integrity Audit Report

## 1. Identified Issues

During manual and automated testing, the following architectural inconsistencies were identified and resolved:

### 1.1 Authentication Route Misalignment
- **Issue**: Standard authentication routes expected at `/api/auth/me` and `/api/auth/logout` were actually residing at the API root (`/api/me`, `/api/logout`). 
- **Impact**: Mobile clients expecting a standard auth prefix received a "Record not found" (404) error, which was incorrectly interpreted as a resource missing error instead of an authentication flow issue.

### 1.2 Resource Access Error Coupling (403 vs 404)
- **Issue**: Unauthorized access to user-related resources was occasionally returning 404 instead of 403. Additionally, empty assignment collections were returning 404 in some contexts due to missing route definitions.
- **Impact**: The frontend could not distinguish between a truly missing user and a user the requester was forbidden from viewing.

### 1.3 Missing Role Enforcement on User Creation
- **Issue**: The system allowed creating users without assigning a role, leading to an "empty" permission context and unpredictable authorization behavior.
- **Impact**: Potential security gaps and inconsistent RBAC enforcement.

---

## 2. Corrections Implemented

### 2.1 Standardized Authentication Routing
- **Change**: Grouped all authentication-sensitive routes under an `auth` prefix.
- **Result**: Hitting `/api/auth/me` without a valid token now correctly triggers the global `AuthenticationException` handler, returning a `401 Unauthorized`.

### 2.2 Decoupled Authorization and Existence
- **Change**: 
    - Aliased `/api/users/{user}/assets` to `/api/users/{user}/assignments` to match frontend expectations.
    - Introduced `user.view.own` permission to explicitly allow users to see their own assignment history without requiring global horizontal visibility.
    - Updated middleware to `permission:user.view|user.view.team|user.view.own`.
- **Result**: 
    - Non-existent IDs -> `404 Record not found`.
    - Unauthorized IDs -> `403 Forbidden`.
    - Own ID / Accessible ID with no data -> `200 OK` with `data: []`.

### 2.3 Default Role Enforcement
- **Change**: Updated `UserController@store` to look for a `role` in the payload. If missing, it automatically attaches the `employee` role during the database transaction.
- **Result**: Every new user now operates under a valid permission context immediately upon creation.

---

## 3. Design Alignment
These changes align the Inventory System backend with industry-standard RESTful API principles:
- **Predictability**: Standardized status codes (401 vs 403 vs 404).
- **Integrity**: Every entity (User) is guaranteed to have a permission context (Role).
- **Usability**: Direct assignment history access for employees without elevated permissions.

## 4. Verification Results
- **Automated Coverage**: 154 passing tests, including explicit regression checks for authentication prefixes, empty collection responses, and role assignment logic.
- **Status Codes**: Verified 401, 403, and 404 separation for all critical user and auth endpoints.
