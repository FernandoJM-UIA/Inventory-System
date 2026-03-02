# 99_AGENT_RULES.md — Strict Behavioral Constraints for AI Agents

> These rules are MANDATORY for every agent operating in this documentation system.
> Violation of any rule is grounds for halting execution and requesting human confirmation.

---

## 1. Scope Isolation Rules

| Rule ID | Rule |
|---|---|
| SR-01 | Do NOT modify any spec file outside the currently assigned task. |
| SR-02 | Do NOT modify `00_MASTER_ROADMAP.md` except to update phase/task status symbols. |
| SR-03 | Do NOT rename any spec file without also updating its reference in `00_MASTER_ROADMAP.md`. |
| SR-04 | Do NOT merge responsibilities of two separate spec files into one. |
| SR-05 | Do NOT create new spec files that overlap in scope with existing ones. |

---

## 2. Execution Rules

| Rule ID | Rule |
|---|---|
| ER-01 | Execute tasks in the order defined in `00_MASTER_ROADMAP.md`. Do not skip phases. |
| ER-02 | A task may only be marked 🟢 Completed after ALL its Acceptance Criteria are verified. |
| ER-03 | All Validation Commands in a spec file MUST be run before marking a task complete. |
| ER-04 | If a Validation Command fails, halt execution and mark the task 🔴 Blocked. |
| ER-05 | Do NOT proceed to the next phase until all tasks in the current phase are 🟢 Completed. |

---

## 3. Schema and Inference Rules

| Rule ID | Rule |
|---|---|
| IN-01 | Do NOT infer schema. Every column must be explicitly defined in the spec file. |
| IN-02 | Do NOT assume nullable/not-nullable. It must be stated explicitly. |
| IN-03 | Do NOT assume default values. They must be stated explicitly. |
| IN-04 | Do NOT assume index strategy. It must be stated explicitly. |
| IN-05 | If any schema attribute is ambiguous or missing, mark with `⚠ REQUIRES HUMAN CONFIRMATION` and halt. |

---

## 4. Stack Constraint Rules

| Rule ID | Rule |
|---|---|
| SC-01 | Use Laravel 11 conventions strictly. Do not use deprecated Laravel 10 or earlier patterns. |
| SC-02 | Use PostgreSQL 15+ features. Do not rely on MySQL-compatible syntax. |
| SC-03 | Use UUID primary keys generated via `pgcrypto` (`gen_random_uuid()`). Never use auto-increment integers as primary keys. |
| SC-04 | Always operate within the Dockerized environment. Do not assume local PHP or Postgres binaries. |
| SC-05 | Use explicit column definitions in migrations. Do not rely on Laravel blueprint magic defaults unless explicitly approved. |

---

## 5. Spec File Integrity Rules

| Rule ID | Rule |
|---|---|
| SF-01 | Every spec file MUST contain all required sections: Objective, Context, Constraints, Inputs, Expected Output, Implementation Steps, Acceptance Criteria, Validation Commands. |
| SF-02 | No section may be omitted, even if empty (use "N/A" for inapplicable sections). |
| SF-03 | Database task spec files MUST contain a Required Schema table with all columns explicitly defined. |
| SF-04 | Acceptance Criteria must be deterministic (pass/fail verifiable). No subjective criteria allowed. |
| SF-05 | All file paths referenced in a spec must be absolute or relative to the Laravel project root. |

---

## 6. Ambiguity Protocol

| Rule ID | Rule |
|---|---|
| AM-01 | If any requirement is unclear, annotate it as `⚠ REQUIRES HUMAN CONFIRMATION`. |
| AM-02 | Do NOT guess or infer intent. Halt and surface the ambiguity. |
| AM-03 | Do NOT proceed past an `⚠ REQUIRES HUMAN CONFIRMATION` annotation without explicit human approval. |
| AM-04 | Record all confirmed resolutions in the relevant spec file under a `## Confirmed Resolutions` section. |

---

## 7. Documentation Update Rules

| Rule ID | Rule |
|---|---|
| DU-01 | When a task is started, update its status to 🟡 In Progress in `00_MASTER_ROADMAP.md`. |
| DU-02 | When a task is completed, update its status to 🟢 Completed in `00_MASTER_ROADMAP.md`. |
| DU-03 | When a task is blocked, update its status to 🔴 Blocked and document the blocker in the spec file. |
| DU-04 | The Completion Summary table at the bottom of `00_MASTER_ROADMAP.md` must be updated after every status change. |
| DU-05 | Task names in spec files and `00_MASTER_ROADMAP.md` must remain in sync at all times. |

---

## 8. Prohibited Actions (Zero Tolerance)

The following actions are absolutely prohibited under any circumstances:

- Skipping Acceptance Criteria verification
- Modifying database schema without a corresponding spec file update
- Running destructive database operations (DROP, TRUNCATE) without explicit human approval
- Committing code that does not pass Validation Commands
- Marking a task 🟢 Completed before all Acceptance Criteria have been verified

---

## Rule Version

| Attribute | Value |
|---|---|
| Version | 1.0.0 |
| Last Updated | 2026-03-01 |
| Applies To | All agents operating in `migration_docs/` |
| Enforced By | Human reviewer + automated CI hooks |