# 🧭 Master Roadmap: JSON → Enterprise PostgreSQL Migration

> **Control Dashboard — Do NOT add implementation details here.**
> This file is the single source of truth for phase status and task linking.
> All implementation detail lives in the referenced spec files.

---

## Global Stack
| Attribute | Value |
|---|---|
| Backend Framework | Laravel 11 |
| Database | PostgreSQL 15+ |
| Auth | Laravel Sanctum |
| Runtime | Dockerized (Nginx + PHP-FPM + Postgres + Redis) |
| Mobile Client | Flutter (Riverpod) |
| Primary Key Strategy | UUID via `pgcrypto` |

---

## Phase Status Legend
| Symbol | Meaning |
|---|---|
| 🟢 | Completed |
| 🟡 | In Progress |
| 🔴 | Blocked |
| ⚪ | Not Started |

---

## Phase 01 — Infrastructure Foundation (Docker First)

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | 🟢 | Create Laravel backend project | [01_create_laravel_project.md](phase_01_infrastructure/01_create_laravel_project.md) |
| 02 | 🟢 | Setup Docker directory structure | [02_setup_docker_structure.md](phase_01_infrastructure/02_setup_docker_structure.md) |
| 03 | 🟢 | Create `docker-compose.yml` | [03_create_docker_compose.md](phase_01_infrastructure/03_create_docker_compose.md) |
| 04 | 🟢 | Boot environment and verify connectivity | [04_boot_environment.md](phase_01_infrastructure/04_boot_environment.md) |
| 05 | 🟢 | Generate Laravel application key | [05_generate_app_key.md](phase_01_infrastructure/05_generate_app_key.md) |

---

## Phase 02 — Database Architecture (Migrations)

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | ⚪ | Enable `pgcrypto` extension | [01_enable_pgcrypto.md](phase_02_database/01_enable_pgcrypto.md) |
| 02 | ⚪ | Location & Category migrations (hierarchical) | [02_location_category_migrations.md](phase_02_database/02_location_category_migrations.md) |
| 03 | ⚪ | Manufacturer & Asset Model migrations | [03_manufacturer_asset_model_migrations.md](phase_02_database/03_manufacturer_asset_model_migrations.md) |
| 04 | ⚪ | User & Role migrations (RBAC foundation) | [04_user_role_migrations.md](phase_02_database/04_user_role_migrations.md) |
| 05 | ⚪ | Core Assets table migration (optimistic locking + JSONB) | [05_core_assets_migration.md](phase_02_database/05_core_assets_migration.md) |
| 06 | ⚪ | Asset History Logs migration | [06_asset_history_logs_migration.md](phase_02_database/06_asset_history_logs_migration.md) |
| 07 | ⚪ | Run all migrations | [07_run_all_migrations.md](phase_02_database/07_run_all_migrations.md) |
| 08 | ⚪ | Create and run core seeders | [08_core_seeders.md](phase_02_database/08_core_seeders.md) |

---

## Phase 03 — RBAC Authorization Engine

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | ⚪ | Implement Eloquent Models | [01_eloquent_models.md](phase_03_rbac/01_eloquent_models.md) |
| 02 | ⚪ | Implement optimistic locking on Asset | [02_optimistic_locking.md](phase_03_rbac/02_optimistic_locking.md) |
| 03 | ⚪ | Configure Global Gate logic in AuthServiceProvider | [03_global_gate_logic.md](phase_03_rbac/03_global_gate_logic.md) |
| 04 | ⚪ | Write strict Action classes for state mutation | [04_action_classes.md](phase_03_rbac/04_action_classes.md) |

---

## Phase 04 — Authentication Layer

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | ⚪ | Install and configure Laravel Sanctum | [01_install_sanctum.md](phase_04_authentication/01_install_sanctum.md) |
| 02 | ⚪ | Implement AuthController (mobile login + token generation) | [02_auth_controller.md](phase_04_authentication/02_auth_controller.md) |

---

## Phase 05 — REST API Layer

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | ⚪ | Create API Resources (JSON response formatting) | [01_api_resources.md](phase_05_api/01_api_resources.md) |
| 02 | ⚪ | Create REST API Controllers | [02_api_controllers.md](phase_05_api/02_api_controllers.md) |
| 03 | ⚪ | Apply Form Requests for validation | [03_form_requests.md](phase_05_api/03_form_requests.md) |
| 04 | ⚪ | Setup API Routes in `routes/api.php` | [04_api_routes.md](phase_05_api/04_api_routes.md) |
| 05 | ⚪ | Test critical paths via Postman/Bruno | [05_api_testing.md](phase_05_api/05_api_testing.md) |

---

## Phase 06 — JSON Prototype Migration (ETL)

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | ⚪ | Place `prototype.json` in `storage/app/legacy.json` | [01_place_prototype_json.md](phase_06_etl/01_place_prototype_json.md) |
| 02 | ⚪ | Create Artisan Command `MigratePrototypeData` | [02_create_artisan_command.md](phase_06_etl/02_create_artisan_command.md) |
| 03 | ⚪ | Implement deduplication and parsing logic | [03_deduplication_parsing.md](phase_06_etl/03_deduplication_parsing.md) |
| 04 | ⚪ | Insert Assets: map static columns + JSONB remainder | [04_insert_assets.md](phase_06_etl/04_insert_assets.md) |
| 05 | ⚪ | Run the ETL migration command | [05_run_migration_command.md](phase_06_etl/05_run_migration_command.md) |

---

## Phase 07 — Connect Flutter (Client Refactor)

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | ⚪ | Remove `shared_preferences` JSON persistence logic | [01_remove_shared_preferences.md](phase_07_flutter/01_remove_shared_preferences.md) |
| 02 | ⚪ | Setup `dio` networking + `flutter_secure_storage` for JWTs | [02_setup_dio_secure_storage.md](phase_07_flutter/02_setup_dio_secure_storage.md) |
| 03 | ⚪ | Implement Riverpod Auth Provider for login state | [03_riverpod_auth_provider.md](phase_07_flutter/03_riverpod_auth_provider.md) |
| 04 | ⚪ | Refactor Repositories to use REST API | [04_refactor_repositories.md](phase_07_flutter/04_refactor_repositories.md) |
| 05 | ⚪ | Update UI: API error handling + 409 conflict handling | [05_update_ui_error_handling.md](phase_07_flutter/05_update_ui_error_handling.md) |

---

## Phase 08 — Production Hardening

| # | Status | Task | Spec File |
|---|---|---|---|
| 01 | ⚪ | Implement Redis caching for user permissions | [01_redis_caching.md](phase_08_production/01_redis_caching.md) |
| 02 | ⚪ | Setup Queue Workers for audit logging | [02_queue_workers.md](phase_08_production/02_queue_workers.md) |
| 03 | ⚪ | Validate Table Partitioning on `asset_history_logs` | [03_table_partitioning.md](phase_08_production/03_table_partitioning.md) |
| 04 | ⚪ | Apply API Rate Limiting | [04_api_rate_limiting.md](phase_08_production/04_api_rate_limiting.md) |

---

## Completion Summary

| Phase | Total Tasks | 🟢 Done | 🟡 In Progress | 🔴 Blocked | ⚪ Pending |
|---|---|---|---|---|---|
| 01 Infrastructure | 5 | 5 | 0 | 0 | 0 |
| 02 Database | 8 | 0 | 0 | 0 | 8 |
| 03 RBAC | 4 | 0 | 0 | 0 | 4 |
| 04 Authentication | 2 | 0 | 0 | 0 | 2 |
| 05 API | 5 | 0 | 0 | 0 | 5 |
| 06 ETL | 5 | 0 | 0 | 0 | 5 |
| 07 Flutter | 5 | 0 | 0 | 0 | 5 |
| 08 Production | 4 | 0 | 0 | 0 | 4 |
| **Total** | **38** | **5** | **0** | **0** | **33** |
