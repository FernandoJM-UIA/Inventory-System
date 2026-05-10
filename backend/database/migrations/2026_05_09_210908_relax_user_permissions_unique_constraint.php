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
        Schema::table('user_permissions', function (Blueprint $table) {
            // Drop the existing unique constraint
            $table->dropUnique(['user_id', 'permission_id']);
            
            // Add a non-unique index for performance lookup
            $table->index(['user_id', 'permission_id'], 'user_permissions_lookup_idx');
        });
    }

    public function down(): void
    {
        Schema::table('user_permissions', function (Blueprint $table) {
            $table->dropIndex('user_permissions_lookup_idx');
            $table->unique(['user_id', 'permission_id']);
        });
    }
};
