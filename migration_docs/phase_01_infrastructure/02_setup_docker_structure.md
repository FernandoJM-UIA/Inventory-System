# Task: Setup Docker Directory Structure

## Objective
Create the required Docker configuration directory structure under `docker/` with subdirectories for Nginx and PHP-FPM configuration files.

## Context
A structured Docker directory keeps container configuration isolated and auditable. This must exist before creating `docker-compose.yml`.

## Constraints
- Laravel version: 11
- PostgreSQL version: 15+
- Dockerized environment: yes
- Must not modify unrelated tables: N/A
- Must not introduce breaking changes: N/A

## Inputs
- Existing `backend/` Laravel project directory (from Task 01).

## Expected Output
The following directory and file structure must exist:

```
docker/
├── nginx/
│   └── default.conf
└── php/
    └── local.ini
```

- `docker/nginx/default.conf` — Nginx server block configuration pointing to Laravel's `public/` directory.
- `docker/php/local.ini` — PHP-FPM overrides (upload limits, memory limits, etc.).

## Required Schema (if database task)
N/A

## Implementation Steps
1. Create directory structure:
   ```bash
   mkdir -p docker/nginx docker/php
   ```
2. Create `docker/nginx/default.conf` with the following content:
   ```nginx
   server {
       listen 80;
       index index.php index.html;
       error_log  /var/log/nginx/error.log;
       access_log /var/log/nginx/access.log;
       root /var/www/public;

       location ~ \.php$ {
           try_files $uri =404;
           fastcgi_split_path_info ^(.+\.php)(/.+)$;
           fastcgi_pass app:9000;
           fastcgi_index index.php;
           include fastcgi_params;
           fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_info;
           fastcgi_param PATH_INFO $fastcgi_path_info;
       }

       location / {
           try_files $uri $uri/ /index.php?$query_string;
           gzip_static on;
       }
   }
   ```
3. Create `docker/php/local.ini` with the following content:
   ```ini
   upload_max_filesize=40M
   post_max_size=40M
   memory_limit=256M
   max_execution_time=600
   ```

## Acceptance Criteria
- `docker/nginx/` directory exists.
- `docker/nginx/default.conf` exists and is non-empty.
- `docker/php/` directory exists.
- `docker/php/local.ini` exists and is non-empty.
- `default.conf` contains `fastcgi_pass app:9000`.
- `local.ini` contains `memory_limit=256M`.

## Validation Commands
```bash
# Verify directory structure
ls docker/nginx docker/php

# Verify nginx config contains fastcgi_pass
grep "fastcgi_pass" docker/nginx/default.conf

# Verify PHP ini contains memory_limit
grep "memory_limit" docker/php/local.ini
```
