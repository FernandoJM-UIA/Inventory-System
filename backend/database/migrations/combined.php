0001_01_01_000001_create_cache_table.php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('cache', function (Blueprint $table) {
            $table->string('key')->primary();
            $table->mediumText('value');
            $table->integer('expiration')->index();
        });

        Schema::create('cache_locks', function (Blueprint $table) {
            $table->string('key')->primary();
            $table->string('owner');
            $table->integer('expiration')->index();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('cache');
        Schema::dropIfExists('cache_locks');
    }
};


0001_01_01_000002_create_jobs_table.php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('jobs', function (Blueprint $table) {
            $table->id();
            $table->string('queue')->index();
            $table->longText('payload');
            $table->unsignedTinyInteger('attempts');
            $table->unsignedInteger('reserved_at')->nullable();
            $table->unsignedInteger('available_at');
            $table->unsignedInteger('created_at');
        });

        Schema::create('job_batches', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->string('name');
            $table->integer('total_jobs');
            $table->integer('pending_jobs');
            $table->integer('failed_jobs');
            $table->longText('failed_job_ids');
            $table->mediumText('options')->nullable();
            $table->integer('cancelled_at')->nullable();
            $table->integer('created_at');
            $table->integer('finished_at')->nullable();
        });

        Schema::create('failed_jobs', function (Blueprint $table) {
            $table->id();
            $table->string('uuid')->unique();
            $table->text('connection');
            $table->text('queue');
            $table->longText('payload');
            $table->longText('exception');
            $table->timestamp('failed_at')->useCurrent();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('jobs');
        Schema::dropIfExists('job_batches');
        Schema::dropIfExists('failed_jobs');
    }
};


2026_04_02_100000_enable_pgcrypto.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        DB::statement('CREATE EXTENSION IF NOT EXISTS "pgcrypto"');
    }
    public function down(): void {
        DB::statement('DROP EXTENSION IF EXISTS "pgcrypto"');
    }
};


2026_04_02_100001_create_departments_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('departments', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('name')->unique();
            $table->timestampsTz();
        });
    }

    public function down(): void {
        Schema::dropIfExists('departments');
    }
};


2026_04_02_100002_create_buildings_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('buildings', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->uuid('department_id');
            $table->foreign('department_id')->references('id')->on('departments')->restrictOnDelete();
            
            $table->string('name');
            $table->timestampsTz();
            
            $table->unique(['department_id', 'name']);
        });
    }

    public function down(): void {
        Schema::dropIfExists('buildings');
    }
};


2026_04_02_100003_create_levels_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('levels', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->uuid('building_id');
            $table->foreign('building_id')->references('id')->on('buildings')->restrictOnDelete();
            
            $table->string('name', 100);
            $table->timestampsTz();
            
            $table->unique(['building_id', 'name']);
        });
    }

    public function down(): void {
        Schema::dropIfExists('levels');
    }
};


2026_04_02_100004_create_locations_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('locations', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->uuid('level_id');
            $table->foreign('level_id')->references('id')->on('levels')->restrictOnDelete();
            
            $table->string('name');
            $table->timestampsTz();
            
            $table->unique(['level_id', 'name']);
        });
    }

    public function down(): void {
        Schema::dropIfExists('locations');
    }
};


2026_04_02_100005_create_users_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('users', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('first_name', 100);
            $table->string('last_name', 100);
            $table->string('email')->unique();
            $table->string('employee_number', 50)->nullable()->unique();
            $table->text('profile_image_url')->nullable();
            
            // Authentication
            $table->string('password');
            $table->boolean('must_change_password')->default(true);
            
            // Org Relations Fixed
            $table->uuid('department_id');
            $table->foreign('department_id')->references('id')->on('departments')->restrictOnDelete();
            
            $table->uuid('building_id')->nullable();
            $table->foreign('building_id')->references('id')->on('buildings')->nullOnDelete();
            
            $table->uuid('level_id')->nullable();
            $table->foreign('level_id')->references('id')->on('levels')->nullOnDelete();
            
            // Manager Hierarchy
            $table->uuid('manager_id')->nullable();
            
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();
            $table->softDeletesTz();
            
            // High Volume Lookup Indexes
            $table->index('department_id');
            $table->index('email');
            $table->index('deleted_at');
        });
        
        // Fast recursive lookups and email optimization
        Schema::table('users', function(Blueprint $table) {
            $table->foreign('manager_id')->references('id')->on('users')->nullOnDelete();
            $table->index('manager_id');
        });
        
        // Postgres-Safe Functional Index for email
        DB::statement("CREATE UNIQUE INDEX users_email_lower_unique ON users (LOWER(email))");
    }

    public function down(): void {
        Schema::dropIfExists('users');
    }
};


2026_04_02_100006_create_roles_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('roles', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('name', 50)->unique();
            $table->timestampsTz();
        });
    }

    public function down(): void {
        Schema::dropIfExists('roles');
    }
};


2026_04_02_100007_create_permissions_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('permissions', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('code', 150)->unique();
            $table->text('description')->nullable();
            $table->timestampsTz();
        });
    }

    public function down(): void {
        Schema::dropIfExists('permissions');
    }
};


2026_04_02_100008_create_categories_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('categories', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('name')->unique();
            $table->timestampsTz();
        });
    }

    public function down(): void {
        Schema::dropIfExists('categories');
    }
};


2026_04_02_100009_create_units_of_measure_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('units_of_measure', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('name', 100)->unique();
            $table->timestampsTz();
        });
    }

    public function down(): void {
        Schema::dropIfExists('units_of_measure');
    }
};


2026_04_02_100010_create_assets_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        // Create Status Enum at DB layer
        DB::statement("DROP TYPE IF EXISTS asset_status_enum CASCADE");
        DB::statement("CREATE TYPE asset_status_enum AS ENUM ('available', 'assigned', 'maintenance', 'lost', 'writtenOff')");

        Schema::create('assets', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('name');
            $table->string('serial_number', 100)->nullable(); // Manually assigned via external
            $table->string('uia_number', 100)->unique();      // Manually assigned via external
            $table->text('image_url')->nullable();
            
            // Relational Fixed
            $table->uuid('category_id');
            $table->foreign('category_id')->references('id')->on('categories')->restrictOnDelete();
            
            $table->uuid('unit_of_measure_id');
            $table->foreign('unit_of_measure_id')->references('id')->on('units_of_measure')->restrictOnDelete();
            
            $table->uuid('location_id');
            $table->foreign('location_id')->references('id')->on('locations')->restrictOnDelete();
            

            $table->text('note')->nullable();
            
            $table->timestampsTz();
            $table->softDeletesTz();
            
            // Fast Filtering Indexes
            $table->index('location_id');
            $table->index('category_id');

            $table->index('deleted_at');
        });
        
        // Add Enum via Raw SQL
        DB::statement("ALTER TABLE assets ADD COLUMN status asset_status_enum DEFAULT 'available'");
        
        // Index the newly raw-added column
        Schema::table('assets', function (Blueprint $table) {
            $table->index('status');
        });
    }

    public function down(): void {
        Schema::dropIfExists('assets');
        DB::statement("DROP TYPE IF EXISTS asset_status_enum CASCADE");
    }
};


2026_04_02_100011_create_pivot_tables.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('role_permissions', function (Blueprint $table) {
            $table->uuid('role_id');
            $table->foreign('role_id')->references('id')->on('roles')->cascadeOnDelete();
            
            $table->uuid('permission_id');
            $table->foreign('permission_id')->references('id')->on('permissions')->cascadeOnDelete();
            
            $table->primary(['role_id', 'permission_id']);
        });

        Schema::create('user_roles', function (Blueprint $table) {
            $table->uuid('user_id');
            $table->foreign('user_id')->references('id')->on('users')->cascadeOnDelete();
            
            $table->uuid('role_id');
            $table->foreign('role_id')->references('id')->on('roles')->cascadeOnDelete();
            
            $table->primary(['user_id', 'role_id']);
        });

        DB::statement("DROP TYPE IF EXISTS permission_effect CASCADE");
        DB::statement("CREATE TYPE permission_effect AS ENUM ('allow', 'deny')");

        Schema::create('user_permissions', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            
            $table->uuid('user_id');
            $table->foreign('user_id')->references('id')->on('users')->cascadeOnDelete();
            
            $table->uuid('permission_id');
            $table->foreign('permission_id')->references('id')->on('permissions')->cascadeOnDelete();
            
            $table->timestampTz('valid_from')->nullable();
            $table->timestampTz('valid_until')->nullable();
            
            $table->uuid('granted_by')->nullable();
            $table->foreign('granted_by')->references('id')->on('users')->nullOnDelete();
            
            $table->timestampsTz();
            $table->unique(['user_id', 'permission_id']);
            $table->index(['user_id', 'permission_id']);
        });
        
        DB::statement("ALTER TABLE user_permissions ADD COLUMN effect permission_effect DEFAULT 'allow'");
        
        // Add CHECK logic for validity
        DB::statement("
            ALTER TABLE user_permissions
            ADD CONSTRAINT check_valid_dates
            CHECK (valid_until IS NULL OR valid_until > valid_from)
        ");
    }

    public function down(): void {
        Schema::dropIfExists('user_permissions');
        DB::statement("DROP TYPE IF EXISTS permission_effect CASCADE");
        Schema::dropIfExists('user_roles');
        Schema::dropIfExists('role_permissions');
    }
};


2026_04_02_100012_create_asset_history_logs_table.php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('asset_history_logs', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            
            $table->uuid('asset_id');
            $table->foreign('asset_id')->references('id')->on('assets')->cascadeOnDelete();
            
            $table->string('action', 50);
            
            $table->uuid('performed_by');
            $table->foreign('performed_by')->references('id')->on('users')->restrictOnDelete();
            
            $table->uuid('target_user')->nullable();
            $table->foreign('target_user')->references('id')->on('users')->restrictOnDelete();
            
            $table->text('notes')->nullable();
            
            // Default current timestamp at DB level
            $table->timestampTz('created_at')->default(DB::raw('CURRENT_TIMESTAMP'));
            
            $table->index(['asset_id', 'created_at']);
            $table->index('created_at');
        });
    }

    public function down(): void {
        Schema::dropIfExists('asset_history_logs');
    }
};


2026_04_02_100013_create_asset_assignments_table.php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('asset_assignments', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            
            $table->uuid('asset_id');
            $table->foreign('asset_id')->references('id')->on('assets')->restrictOnDelete();
            
            $table->uuid('user_id');
            $table->foreign('user_id')->references('id')->on('users')->restrictOnDelete();
            
            $table->uuid('assigned_by');
            $table->foreign('assigned_by')->references('id')->on('users')->restrictOnDelete();
            
            $table->timestampTz('assigned_at')->default(DB::raw('CURRENT_TIMESTAMP'));
            $table->timestampTz('returned_at')->nullable();
            
            $table->text('notes')->nullable();
            
            $table->timestampsTz();
            
            $table->index('user_id');
            $table->index('assigned_at');
            $table->index('returned_at');
        });

        // 1. UNIQUE constraint for active assignments
        DB::statement('CREATE UNIQUE INDEX unique_active_asset_assignment ON asset_assignments (asset_id) WHERE returned_at IS NULL');

        // 2. Synchronize Asset Status Automatically via Trigger
        DB::unprepared("
            CREATE OR REPLACE FUNCTION sync_asset_status_on_assignment()
            RETURNS TRIGGER AS $$
            BEGIN
                IF (TG_OP = 'INSERT') THEN
                    UPDATE assets SET status = 'assigned' WHERE id = NEW.asset_id;
                ELSIF (TG_OP = 'UPDATE') THEN
                    IF NEW.returned_at IS NULL THEN
                        UPDATE assets SET status = 'assigned' WHERE id = NEW.asset_id;
                    ELSE
                        UPDATE assets SET status = 'available' WHERE id = NEW.asset_id;
                    END IF;
                END IF;
                RETURN NEW;
            END;
            $$ LANGUAGE plpgsql;
        ");

        DB::unprepared("
            CREATE TRIGGER trigger_sync_asset_status
            AFTER INSERT OR UPDATE ON asset_assignments
            FOR EACH ROW EXECUTE FUNCTION sync_asset_status_on_assignment();
        ");
    }

    public function down(): void {
        DB::unprepared("DROP TRIGGER IF EXISTS trigger_sync_asset_status ON asset_assignments");
        DB::unprepared("DROP FUNCTION IF EXISTS sync_asset_status_on_assignment()");
        Schema::dropIfExists('asset_assignments');
    }
};


