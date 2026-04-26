# Enterprise Database Architecture Report
## Modernization & Scaling to PostgreSQL

---

### 1️⃣ Executive Summary (Architecture Overview)

The Inventory Application is transitioning from a JSON-based prototype framework (NoSQL/Firestore) to a production-ready PostgreSQL architecture. This transition is essential for ensuring data integrity, scalability (supporting 10k+ assets and 1k+ users seamlessly), and centralized security enforcement. 

The redesigned architecture achieves **Third Normal Form (3NF)** at a minimum, eliminating redundant data and enforcing explicit relational contracts. A foundational pillar of this redesign is a robust, granular **Role-Based Access Control (RBAC)** system. This RBAC design follows a default-deny principle, modeling stable organizational roles while utilizing highly granular, action-based permission codes (e.g., `asset.update.location`) for backend evaluation.

Designed for university IT infrastructure, this architecture is rigid in compliance, scalable in design, and fully auditable.

---

### 2️⃣ Full Database Schema

> **Primary Key Strategy (UUID v7)**
> To easily support mobile-first detached creation and multi-server environments while preventing BTREE index fragmentation, **UUID (v7 preferred, or fallback to GenRandom v4)** is recommended for all Primary Keys unless sequential integers are strictly advantageous (like in pure lookup tables without wide distribution requirements).

#### A. Core RBAC Tables

```sql
-- 1. Permissions definition
CREATE TABLE permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(150) UNIQUE NOT NULL, -- Format: resource.action.scope (e.g., asset.create.department)
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 2. Organizational Roles
CREATE TABLE roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(50) UNIQUE NOT NULL, -- e.g., 'Admin', 'Supervisor', 'Employee'
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 3. Role to Permissions (Junction)
CREATE TABLE role_permissions (
    role_id UUID NOT NULL,
    permission_id UUID NOT NULL,
    PRIMARY KEY (role_id, permission_id),
    CONSTRAINT fk_rp_role FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_rp_permission FOREIGN KEY (permission_id) REFERENCES permissions(id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 4. Users Table
CREATE TABLE users (
    id UUID PRIMARY KEY, -- Maps to external Auth provider UID or generated natively
    role_id UUID NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    employee_id VARCHAR(50) UNIQUE,
    -- ... physical location associations omitted for brevity ...
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMPTZ, -- Soft delete

    CONSTRAINT fk_user_role FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
```

#### B. Optional Phase 2 – Prepare Structure
*(Permission Overrides for specific edge-case exception logic without altering broad organizational roles)*

```sql
CREATE TYPE permission_effect AS ENUM ('allow', 'deny');

CREATE TABLE user_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    permission_id UUID NOT NULL,
    effect permission_effect NOT NULL DEFAULT 'allow',
    valid_from TIMESTAMPTZ,
    valid_until TIMESTAMPTZ,
    granted_by UUID, -- The administrator who granted this override
    reason TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_up_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_up_perm FOREIGN KEY (permission_id) REFERENCES permissions(id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_up_grantor FOREIGN KEY (granted_by) REFERENCES users(id) ON DELETE SET NULL ON UPDATE CASCADE
);
-- Recommended Index for rapid override lookups during authentication
CREATE INDEX idx_user_perms_active ON user_permissions(user_id, permission_id) WHERE valid_until IS NULL OR valid_until > CURRENT_TIMESTAMP;
```

#### C. Core Operational Structure (Assets)

```sql
CREATE TYPE asset_status_enum AS ENUM ('available', 'assigned', 'maintenance', 'writtenOff');

CREATE TABLE assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    serial_number VARCHAR(100) UNIQUE NOT NULL,
    uia_number VARCHAR(100) UNIQUE NOT NULL,
    status asset_status_enum DEFAULT 'available',
    
    -- Location & Categorization Logic (assuming separate reference tables exist)
    location_id UUID NOT NULL, -- FK to locations(id) ON DELETE RESTRICT
    
    -- Assignment Logic
    assigned_to UUID,
    assigned_by UUID,
    assigned_date TIMESTAMPTZ,
    
    -- Auditing
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT fk_asset_assignee FOREIGN KEY (assigned_to) REFERENCES users(id) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_asset_assigner FOREIGN KEY (assigned_by) REFERENCES users(id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- Recommended Indexes for Assets
CREATE INDEX idx_assets_status ON assets(status);
CREATE INDEX idx_assets_assignee ON assets(assigned_to);
CREATE INDEX idx_assets_location ON assets(location_id);
```

#### D. Integrity & Audit Log Structure

```sql
CREATE TABLE asset_history_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    asset_id UUID NOT NULL,
    action VARCHAR(50) NOT NULL, -- e.g. 'CREATED', 'ASSIGNED', 'MAINTENANCE'
    performed_by UUID,
    target_user UUID,
    notes TEXT,
    timestamp TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT fk_history_asset FOREIGN KEY (asset_id) REFERENCES assets(id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_history_actor FOREIGN KEY (performed_by) REFERENCES users(id) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_history_target FOREIGN KEY (target_user) REFERENCES users(id) ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX idx_history_asset_id ON asset_history_logs(asset_id);
```

---

### 3️⃣ Table-by-Table Explanation

*   **`permissions`**: The atomic dictionary of allowed actions. The `code` (e.g., `asset.assign.all`, `asset.assign.department`) serves as the strict contractual string checked by the Backend middleware.
*   **`roles`**: High-level organizational classifications (e.g., "Supervisor", "IT Staff"). Roles are inherently static and stable, acting as containers for sets of permissions.
*   **`role_permissions`**: The many-to-many junction that assigns granular capabilities to broad roles. If a role is deleted, its mappings vanish (`CASCADE`).
*   **`users`**: Represents individuals executing actions. By directly tying `users.role_id` to `roles.id`, we strictly categorize users. `ON DELETE RESTRICT` ensures an active role cannot be deleted if users still possess it.
*   **`user_permissions` (Optional Phase 2)**: Overrides the group role logic. Designed for edge cases, like explicitly denying an employee access to a specific building temporarily, or granting a junior employee momentary supervisor capabilities documented with `reason` and `granted_by`.
*   **`assets`**: The core physical entities. Status enum constraints enforce data validity. Foreign keys targeting `users` use `SET NULL` on delete, preserving the physical asset record even if an employee record is wiped.
*   **`asset_history_logs`**: An immutable, append-only ledger vital for auditability. It cascades from `assets` (if an asset is irrevocably wiped from the DB, its history goes with it) but only soft-detaches (`SET NULL`) from `users` to maintain historical accountability.

---

### 4️⃣ Entity Relationship Diagram (Textual Representation)

```text
+-------------------+       +-----------------------+       +-------------------+
|      roles        |       |   role_permissions    |       |    permissions    |
+-------------------+       +-----------------------+       +-------------------+
| PK: id            |<------+ FK: role_id           |       | PK: id            |
| UQ: name          |   +---| FK: permission_id     |------>| UQ: code          |
|     description   |   |   +-----------------------+       |     description   |
|     ...           |   |                                   |     ...           |
+-------------------+   |                                   +-------------------+
        ^               |
        | (1:N)         |                                   +-------------------+
        v               |                                   |  user_permissions |
+-------------------+   |                                   |    (PHASE 2)      |
|      users        |   |                                   +-------------------+
+-------------------+   |                                   | PK: id            |
| PK: id            |<--------------------------------------+ FK: user_id       |
| FK: role_id       |   +-----------------------------------+ FK: permission_id |
| UQ: email         |                                       |     effect        |
| UQ: employee_id   |                                       |     granted_by    |
|     is_active     |                                       +-------------------+
|     ...           |
+-------------------+
        ^  ^
        |  | (1:N Assignment)
        |  v
        | +-------------------+       +-----------------------+
        | |      assets       |       |  asset_history_logs   |
        | +-------------------+       +-----------------------+
        | | PK: id            |       | PK: id                |
        +-| FK: assigned_to   |<------+ FK: asset_id          |
          | FK: assigned_by   |       | FK: performed_by      |
          | UQ: serial_number |       | FK: target_user       |
          |     ...           |       |     action            |
          +-------------------+       +-----------------------+
```

---

### 5️⃣ Authorization Evaluation Flow Explanation

The backend architecture must implement a centralized middleware (e.g., inside FastAPI, Express, or Spring Boot) enforcing a **Default Deny Strategy**:

1. **Authentication Intercept**: A route is hit (`POST /api/assets`). The backend identifies the user via their JWT/Session token (yielding the `user_id`).
2. **Permission Requirement**: The route demands the `asset.create` permission string.
3. **Role Base Evaluation**:
   * The system joins the user's `role_id` against `role_permissions` mapping to `permissions`.
   * *Does the role possess `asset.create`?*
4. **Phase 2 Override Check** (If enabled):
   * *Is there an explicit `deny` in `user_permissions`?* (Deny takes precedence over Role Allow).
   * *Is there an explicit `allow` in `user_permissions`?* (Allow overrides Role Deny if valid dates align).
5. **Execution or Rejection**: If the evaluation returns true, proceeding to controller logic. Otherwise, `403 Forbidden` is returned.

> **Auditability Hook:** The backend evaluates the JWT to extract `user_id`. Upon successfully transacting `POST /api/assets`, the service automatically generates an `asset_history_logs` record embedding the `performed_by` ID, guaranteeing no rogue external calls decouple an action from the actor.

---

### 6️⃣ Recommendations for Future Scalability

1. **Caching Layer (Redis):** Evaluating complex JOINs for every HTTP request can impact the database at a high scale. The backend should cache the user's explicit permission array (`['asset.view', 'asset.create']`) in Redis upon login, invalidating the cache instantly if the user's Role or Phase 2 overrides are modified.
2. **Active vs Active/Historical Partitioning:** To support over 100k+ assets with high throughput over years of usage, `asset_history_logs` should utilize **Table Partitioning** by `timestamp` (e.g., month-by-month partitions) to optimize query speed when loading recent historical dashboards.
3. **Optimistic Locking for Concurrent Assignment:** Include a `version INT DEFAULT 1` column on `assets`. Upon any update, the backend executes `UPDATE assets SET ... version = version + 1 WHERE id = :id AND version = :version_provided`. If zero rows are heavily modified, a concurrent modification exception is thrown, preventing race conditions where two supervisors assign the same asset simultaneously.
4. **Row-Level Security (RLS):** If tenant isolation (e.g., separating university departments) becomes a requirement, utilize PostgreSQL's native RLS policies tied to the backend DB connection context, enforcing physical data segregation without complex application query rewrites.
