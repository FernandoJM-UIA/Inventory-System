# Technical API Contract: IAMS Production

**Revision:** 1.2 (Deep Dive)  
**Security Model:** Laravel Sanctum (Bearer Token)  
**Standard Response:** `App\Traits\ApiResponse`

---

## 🔒 0. GLOBAL HEADERS & ERROR ENVELOPE

### Headers
*   `Accept: application/json` (Required)
*   `Content-Type: application/json`
*   `Authorization: Bearer {token}` (Required for `/api/auth/*` and CRUD)

### Standard Response Envelope (200, 201)
```json
{
  "success": true,
  "message": "Human readable summary",
  "data": { ... } // Resource, Collection, or null
}
```

### Standard Error Envelope (401, 403, 404, 422, 409)
```json
{
  "success": false,
  "message": "Technical explanation",
  "errors": { ... } // Only for 422 (key-value pair of field: [messages])
}
```

---

## 🛡️ 1. AUTHENTICATION MODULE

### 1.1 Login
*   **Endpoint:** `POST /api/login`
*   **Auth Required:** No
*   **Request Body:**
    ```json
    {
      "email": "user@example.com",
      "password": "unhashed_password"
    }
    ```
*   **Success Response (200):**
    ```json
    {
      "success": true,
      "data": {
        "token": "tokenString",
        "user": { "id": "uuid", "email": "...", "full_name": "..." }
      }
    }
    ```
*   **Failure (401):** `{"success":false, "message":"Invalid credentials"}`
*   **Failure (403):** `{"success":false, "message":"User inactive"}`

### 1.2 Get Current Session Info
*   **Endpoint:** `GET /api/auth/me`
*   **Auth Required:** Yes
*   **Response (200):** Full `UserResource` including `effective_permissions`.

### 1.3 Logout
*   **Endpoint:** `POST /api/auth/logout`
*   **Auth Required:** Yes
*   **Response (200):** `{"success":true, "message":"Logged out successfully"}`

---

## 📦 2. ASSET MANAGEMENT MODULE

### 2.1 List Assets
*   **Endpoint:** `GET /api/assets`
*   **Query Params:** `page`, `search`, `status`
*   **Success Response (200):** paginated collection.

### 2.2 Create Asset
*   **Endpoint:** `POST /api/assets`
*   **Permission:** `asset.create`
*   **Request Body:**
    ```json
    {
      "name": "Asset Name",
      "serial_number": "optional-string",
      "uia_number": "unique-required-string",
      "category_id": "uuid",
      "unit_of_measure_id": "uuid",
      "location_id": "uuid",
      "notes": "optional-string",
      "image_url": "optional-url"
    }
    ```
*   **Failure (422):** Validation error (e.g., duplicated `uia_number`).

### 2.3 Update Status / Lifecycle
*   **Endpoint:** `PUT /api/assets/{uuid}/status`
*   **Permission:** `asset.change_status`
*   **Request Body (Strict Mode):**
    ```json
    {
      "status": "assigned", // available|assigned|maintenance|lost|writtenOff
      "assigned_to": "uuid", // Required ONLY if status=assigned
      "return_deadline": "2026-12-01", // Optional
      "notes": "String" // Optional
    }
    ```
*   **Failure (409):** Transition conflict (e.g., trying to assign an already assigned asset).

---

## 👥 3. USER & PERMISSION MODULE

### 3.1 Get User Assignments
*   **Endpoint:** `GET /api/users/{uuid}/assignments`
*   **Description:** Returns current and past assets assigned to this user.
*   **Success (200):** List of assignment objects.

### 3.2 Grant Permissions (Batch)
*   **Endpoint:** `POST /api/users/{uuid}/permissions`
*   **Permission:** `user.permission.grant`
*   **Request Body:**
    ```json
    {
      "permissions": [
        {
          "code": "asset.view",
          "effect": "allow", // allow|deny
          "scope": "team", // own|team|all
          "allowed_statuses": ["available"], // specific sub-rule
          "valid_from": "2026-01-01",
          "valid_until": "2026-06-01"
        }
      ]
    }
    ```

---

## 🔍 4. LOOKUP TABLES

| Module | Route | Fields |
| :--- | :--- | :--- |
| **Categories** | `/categories` | `name`, `description` |
| **Locations** | `/locations` | `name`, `level_id` |
| **Units** | `/units` | `name`, `abbreviation` |
| **Departments** | `/departments` | `name` |
| **Buildings** | `/buildings` | `name`, `department_id` |
| **Levels** | `/levels` | `name`, `building_id` |

---

## 📉 5. ERROR CASE MATRIX

| Code | Scenario | Payload Hint |
| :--- | :--- | :--- |
| **401** | Token expired or invalid | `{"message": "Unauthenticated."}` |
| **403** | Missing required permission | `{"message": "You do not have the required permission: [node]"}` |
| **404** | Invalid UUID or deleted resource | `{"message": "Resource not found"}` |
| **422** | Duplicate serial/UIA or missing required field | `{"errors": {"uia_number": ["The uia number has already been taken."]}}` |
| **409** | Logical conflict (e.g., delete asset with active assignment) | `{"message": "Cannot delete asset with active assignment"}` |
