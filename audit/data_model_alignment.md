# Data Model Alignment: IAMS Integration

**Revision:** 1.0  
**Architect:** Senior Full Stack Architect  

This document defines the mapping between the production Laravel backend and the Flutter mobile application entities.

---

## 📦 1. ENTITY: ASSET

| Field | Backend (Laravel) | Flutter (Dart) | Status | Transformation |
| :--- | :--- | :--- | :--- | :--- |
| Primary Key | `id` (UUID String) | `id` (String) | ✅ | None. |
| Name | `name` | `name` | ✅ | None. |
| Serial Num | `serial_number` | `serialNumber` | ❌ | snake_case -> camelCase |
| UIA Num | `uia_number` | `uiaNumber` | ❌ | snake_case -> camelCase |
| Category | `category` (Object) | `sectionId` (String) | ❌ | **CRITICAL**: Flutter expects a String ID, backend returns fully nested Object. |
| Location | `location` (Object) | `locationId` (String) | ❌ | Backend returns Object; Flutter must extract ID or support Nesting. |
| Status | `status` (Enum) | `status` (Enum) | ⚠️ | Ensure Enum strings match exactly (available, assigned, etc). |
| Image | `image_url` | `imageUrl` | ❌ | snake_case -> camelCase |
| Created | `created_at` (ISO) | `createdAt` (DateTime) | ❌ | Parse ISO 8601 string to DateTime. |
| Notes | `notes` | `customNotes` | ❌ | Field name mapping required. |

---

## 👥 2. ENTITY: USER

| Field | Backend (Laravel) | Flutter (Dart) | Status | Transformation |
| :--- | :--- | :--- | :--- | :--- |
| Primary Key | `id` (UUID String) | `id` (String) | ✅ | None. |
| Email | `email` | `email` | ✅ | None. |
| First Name | `first_name` | `firstName` | ❌ | snake_case -> camelCase |
| Last Name | `last_name` | `lastName` | ❌ | snake_case -> camelCase |
| Role | `roles` (Array) | `role` (Enum) | ❌ | **CRITICAL**: Backend supports Multi-role; Flutter is mapped to single Enum. |
| Manager | `manager` (Object) | `managerId` (String) | ❌ | Flutter needs to be updated to support nested Manager or ID. |
| Active | `is_active` | `isActive` | ❌ | snake_case -> camelCase |
| Profile Img | `profile_image_url` | `photoUrl` | ❌ | Field name mapping required. |
| Permissions | `effective_permissions` | N/A | ❌ | **MISSING**: Must be added to Flutter User Model for local authorization logic. |

---

## 📝 3. ENTITY: ASSIGNMENT (ASSET HISTORY)

*Note: In Flutter, this is partially merged with AssetModel and HistoryLogModel.*

| Field | Backend (Laravel) | Flutter (Dart) | Status | Transformation |
| :--- | :--- | :--- | :--- | :--- |
| Primary Key | `id` (UUID) | `id` (String) | ✅ | None. |
| Asset ID | `asset_id` | `assetId` | ❌ | snake_case -> camelCase |
| User ID | `user_id` | `targetUserId` | ⚠️ | Field name mapping required. |
| Performed By| `performed_by` (ID) | `performedByUserId` | ⚠️ | Mapping required. |
| Dates | `assigned_at`, `returned_at`| `timestamp` | ❌ | Flutter currently uses a single timestamp; backend splits state. |
| Action | `action` | `action` | ⚠️ | Map Backend strings to Flutter `AssetAction` Enum. |

---

## 🔐 4. ENTITY: PERMISSION

| Field | Backend (Laravel) | Flutter (Dart) | Status | Transformation |
| :--- | :--- | :--- | :--- | :--- |
| Code | `code` (e.g. `asset.view`) | `String` | ✅ | None. |
| Effect | `effect` (allow/deny) | N/A | ❌ | **MISSING**: Necessary for override handling. |
| Scope | `scope` (own/team/all) | N/A | ❌ | **MISSING**: Necessary for data filtering (Admin vs Supervisor). |
| Constraints | `allowed_statuses` (Array) | N/A | ❌ | **MISSING**: Critical for business logic logic (e.g. who can mark as lost). |

---

## 💡 ALIGNMENT SUMMARY

### 1. Naming Standards
The backend follows strict `snake_case`. The Flutter models use `camelCase`. 
*   **Recommendation:** Use `json_serializable` with `@JsonSerializable(fieldRename: FieldRename.snake)` to handle 100% of these cases automatically without manual string mapping in factories.

### 2. Nested Objects vs. IDs
Backend Resources (`AssetResource`, `UserResource`) return fully hydrated related objects (Category, Location, Manager) but do NOT include the raw IDs (e.g. `category_id`).
*   **Requirement:** Flutter models must be updated to accept nested generic Map or Object types for relationships instead of primitive ID Strings.

### 3. Permission Objects
The mobile app currently treats authentication as "Logged In = Yes/No".
*   **Requirement:** Create a `Permission` class in Flutter that mirrors the backend pivot data (`effect`, `scope`, `allowed_statuses`). This is vital for the "Change Status" screen to prevent users from seeing options they cannot authorized to perform.
