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
