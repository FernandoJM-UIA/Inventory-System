# Task: Create Laravel Backend Project

## Objective
Create a new Laravel 11 project using Composer inside the designated backend directory.

## Context
This is the first task of Phase 01. The Laravel project is the foundation of the entire backend system. It must exist before any Docker, database, or API work can begin.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A (no database exists yet)
- Must not introduce breaking changes: N/A (greenfield)

## Inputs
- Host machine with Docker and Composer installed
- Empty target directory for the backend project

## Expected Output
- A fully initialized Laravel 11 project directory named `backend/`
- `.env` file present (copied from `.env.example`)
- `vendor/` directory populated (all Composer dependencies installed)

## Required Schema (if database task)
N/A — No database schema involved in this task.

## Implementation Steps
1. From the host machine, run:
   ```bash
   composer create-project laravel/laravel backend "^11.0"
   ```
2. Verify the directory `backend/` was created and contains `artisan`.
3. Copy `.env.example` to `.env`:
   ```bash
   cp backend/.env.example backend/.env
   ```
4. Do NOT generate the app key yet — that is covered in Task `05_generate_app_key.md`.

## Acceptance Criteria
- `backend/artisan` file exists.
- `backend/composer.json` specifies `"laravel/framework": "^11.0"`.
- `backend/vendor/` directory is non-empty.
- `backend/.env` file exists and is copied from `.env.example`.

## Validation Commands
```bash
# Verify artisan exists
ls backend/artisan

# Verify Laravel version
cat backend/composer.json | grep '"laravel/framework"'

# Verify vendor directory
ls backend/vendor | head -5

# Verify .env
ls backend/.env
```
