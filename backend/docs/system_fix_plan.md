# System Fix Plan

## Exact Fixes Required

**1. Model Mass Assignment Security Hardening**
- *Files:* `app/Models/Asset.php`, `Category.php`, `Location.php`, `UnitOfMeasure.php`, `Department.php`, `Building.php`, `Level.php`, `Role.php`, `Permission.php`.
- *Fix:* Replace all `$guarded = []` vulnerabilities. Fix the syntax error in `Asset.php` removing associative arrays from standard indexed array logic explicitly.
- *Risk:* Low. Purely structural protection.

**2. User Control Generation**
- *New Files:* `app/Http/Controllers/Api/UserController.php`, `app/Http/Requests/User/StoreUserRequest.php`, `app/Http/Requests/User/UpdateUserRequest.php`.
- *Fix:* Generate full CRUD logic executing password hashing on store payloads and verifying RBAC (`user.manage` / `user.create` / etc) permissions natively.
- *Risk:* Medium. Injects new active endpoint surfaces natively to production domains.

**3. Express Route Injection**
- *Files:* `routes/api.php`
- *Fix:* Map the new controller resources bound rigidly behind `auth:sanctum` and required RBAC gates.

**4. AssetAssignment Table/Property Alignment**
- *Files:* `database/migrations/*`, `app/Http/Requests/Asset/AssignAssetRequest.php`.
- *Fix:* Ensure the assignments workflow perfectly matches `note` payload requirements natively adjusting to any frontend parameter alignment shifts.
- *Risk:* Low.

**5. Complete Automation Testing Suite**
- *New Files:* 
  - `tests/Feature/AuthTest.php`
  - `tests/Feature/UserWorkflowTest.php`
  - `tests/Feature/AssetWorkflowTest.php` 
  - `tests/Feature/AssignmentWorkflowTest.php`
  - `tests/Feature/RBACSecurityTest.php`
- *Fix:* Test all boundary conditionals covering Admin dominance against Auditor scoped limitations natively isolating vulnerabilities prior to Flutter consumption.
