# Flutter Application Audit: "InventoryOriginal"

**Target Folder:** `/lib`  
**Assessment Date:** April 26, 2026  
**Architect:** Senior Full Stack Architect  

This audit identifies the current state of the original Flutter prototype to prepare it for 1:1 integration with the production Laravel backend.

---

## 🏗️ 1. CORE ARCHITECTURE

### 1.1 Model Identity
*   **Asset:** `lib/features/assets/data/models/asset_model.dart`.
*   **User:** `lib/features/auth/data/models/user_model.dart`.
*   **History Log:** `lib/features/assets/data/models/asset_history_log_model.dart`.
*   **User Profile:** `lib/features/user_management/data/models/user_profile_model.dart`.

### 1.2 Screen Registry
| Module | Key Screens |
| :--- | :--- |
| **Dashboard** | `DashboardScreen` (Navigation), `DashboardHomeScreen` (Stats) |
| **Assets** | `AssetListScreen`, `AssetDetailsScreen`, `AssetFormScreen`, `AssetAssignmentScreen` |
| **Search** | `GuestLookupScreen` (Barcode/UIA lookup) |
| **Users** | `UserListScreen`, `UserDetailsScreen`, `UserFormScreen` |
| **Admin** | `SettingsScreen`, `RolesPermissionsScreen` (Placeholder) |
| **Auth** | `LoginScreen` |

### 1.3 State Management (Riverpod)
*   **Framework:** `flutter_riverpod` (v2.5.1).
*   **Controllers:** 
    - `AuthController`: Manages auth state (Authenticated / Unauthenticated).
    - `AssetController`: Handles asset listing, filtering, and CRUD operations.
    - `UserController`: Handles employee management for admins/supervisors.
    - `HistoryController`: Manages audit logs for specific assets.

### 1.4 Mock Repositories
*   `AssetRepositoryImpl`: Injected with `AssetLocalDataSource` (SharedPrefs).
*   `UserRepositoryImpl`: Injected with `UserLocalDataSource` (SharedPrefs).
*   `AuthRepositoryImpl`: Injected with `AuthMockDataSource`.

---

## 🔁 2. COMPONENT MAPPING (Mock → Real)

| Mock Repository Method | Target Backend Endpoint | Complexity |
| :--- | :--- | :--- |
| `AssetLocalDataSource.getAssets()` | `GET /api/assets` | **MEDIUM** |
| `AssetLocalDataSource.updateAsset()` | `PUT /api/assets/{uuid}` | **HIGH** (Contracts) |
| `AuthMockDataSource.login()` | `POST /api/login` | **LOW** |
| `UserLocalDataSource.getUsers()` | `GET /api/users` | **MEDIUM** |
| `AssetLocalDataSource.logHistory()` | `PUT /api/assets/{uuid}/status` | **CRITICAL** |

---

## 🔍 3. DISCOVERY & GAP ANALYSIS

### 3.1 Firebase Remnants (TECH DEBT)
*   **Dependencies:** `firebase_core`, `firebase_auth`, and `cloud_firestore` are present in `pubspec.yaml` but unused in the primary logic flow.
*   **Unused Files:** `lib/features/assets/data/datasources/asset_firebase_datasource.dart` is a placeholder shell.
*   **Action:** Purge all Firebase from the build graph to reduce APK size and build times.

### 3.2 Hardcoded Values (RISKS)
*   **Role Logic:** Role-based navigation is hardcoded in `lib/features/dashboard/presentation/screens/dashboard_screen.dart` based on a local `UserRole` enum.
*   **Status Mapping:** Asset status strings (available, assigned, etc.) are hardcoded in factories.
*   **Dropdown Data:** Lookup data (Departments, Units) is currently auto-populated in `LocalDataSource` files.

### 3.3 Missing Functionality
1.  **Permissions Management:** The `RolesPermissionsScreen` exists as a UI skeleton only. No logic for fetching or batch-granting permission overrides.
2.  **Assignment Flow Complexity:** The current "Assign" screen lacks support for **Return Deadlines** and **Metadata Notes** required by the production backend.
3.  **Audit History:** The frontend history view assumes a simple "Timestamp + Action" list. The backend provides a more complex `performed_by` (Employee) and `target_user` (Recipient) relationship that needs to be rendered.
4.  **Error Handling UI:** No centralized logic for mapping 422 validation errors (from Laravel) to UI text form fields.
