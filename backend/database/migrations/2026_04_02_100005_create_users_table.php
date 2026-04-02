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
