# Migration Roadmap & Risk Strategy

**Project:** IAMS - Integration Phase  
**Source:** "InventoryOriginal" (Mock Prototype)  
**Destination:** Production Laravel Backend  

---

## 🔁 PART 6 — MIGRATION PLAN

This plan follows an "Incremental Substitution" strategy, replacing mock data sources feature-by-feature while keeping the UI functional.

### Phase 1: Authentication & Infrastructure (Foundation)
*   **Networking:** Install `dio`, `flutter_secure_storage`, and `json_serializable`.
*   **Base Layer:** Implement `ApiClient` with `AuthInterceptor`.
*   **Auth Service:** Connect `login` and `logout` to real endpoints.
*   **Session Hydration:** Implement `GET /auth/me` to fetch initial profile and `effective_permissions`.
*   **Success Metric:** User can log in with production credentials and reach the Dashboard.

### Phase 2: Asset Intelligence (Read-Only)
*   **Model Refactor:** Update `AssetModel` to handle `snake_case` mapping and integer/UUID primary keys.
*   **Repository Swap:** Replace `AssetLocalDataSource` with `AssetApi` for fetching.
*   **Pagination:** Update `AssetListScreen` to support server-side pagination and search queries.
*   **Success Metric:** Real assets from the database appear in the list with correct categories and locations.

### Phase 3: Asset Detail & Audit (Deep Read)
*   **Detail Hydration:** Connect `AssetDetailsScreen` to `GET /assets/{id}`.
*   **Relationship Mapping:** Ensure "Category" and "Location" names display correctly from nested objects.
*   **History Logs:** Map `GET /assets/{id}/history` to the timeline view.
*   **Success Metric:** Full audit trail for a specific asset is visible on mobile.

### Phase 4: Lifecycle Transactions (Write Operations)
*   **Status Management:** Connect the "Change Status" and "Assign" flows to `PUT /assets/{id}/status`.
*   **Conflict Handling:** Implement UI feedback for `409 Conflict` (e.g., trying to assign an asset already checked out).
*   **Validation:** Map Laravel's `422 errors` to the form fields in `AssetFormScreen`.
*   **Success Metric:** Users can successfully assign/return assets and have it reflected in the DB history.

### Phase 5: Administration & RBAC (Final Integration)
*   **User Management:** Connect `GET /users` and `POST /users` to the backend.
*   **Permission Overrides:** Implement the UI for batch permissions grant/revoke.
*   **Tech Debt Purge:** Delete all remaining Firebase and Mock files.
*   **Success Metric:** Full administrative control is established via the mobile interface.

---

## ⚠️ PART 7 — RISK ANALYSIS

### 7.1 Technical Breaking Points
| Risk | Description | Mitigation |
| :--- | :--- | :--- |
| **ID Type Mismatch** | Local mocks might use `ints` while Production uses `UUIDs`. | Ensure `AssetModel.id` is strictly `String` and never cast to `int`. |
| **Silent Failures** | Errors from Laravel (HTML responses if not using `Accept: application/json`) can crash the parser. | Strict `LogInterceptor` and standard `ApiResponse` validator. |
| **Nullability** | Prototyped fields like `serialNumber` might be treated as required, but are NULL in real DB. | Use `String?` in all models for non-primary fields. |

### 7.2 Backend Assumptions (Constraints)
*   **Strict Transitions:** The backend rejects status changes that don't make sense (e.g., from `maintenance` to `assigned`). The UI must be updated to disable invalid options based on current asset state.
*   **Mandatory Relationships:** You cannot create an asset without a `category_id` and `location_id`. The Flutter forms currently might allow empty creates; this will trigger 422s.

### 7.3 UX Inconsistencies
*   **Data Lag:** Mock data is instantaneous; real API calls have latency. **Impact:** Every screen needs a `Shimmer` or `CircularProgressIndicator` during fetch states.
*   **Pagination Japs:** Listing 1,000+ real assets vs 10 mock assets. **Impact:** Must implement infinite scroll or explicit page buttons to prevent memory overflow in Flutter.

### 7.4 Validation Mismatches
*   **Unique Constraints:** The backend enforces uniqueness on `uia_number` and `email`. The mobile app currently only checks for "not empty".
*   **Error Parsing:** Flutter must be programmed to handle the `errors` nested object:
    `{ "errors": { "email": ["Already taken"] } }`. 
    If not handled, the user will see a generic "Error 422" instead of a specific message on the field.
