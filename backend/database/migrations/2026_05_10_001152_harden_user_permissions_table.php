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
        // 1. Data Cleanup: Remove exact duplicates (same user, permission, effect, and interval)
        // Keep the oldest record (min id or min created_at)
        DB::statement("
            DELETE FROM user_permissions a
            USING user_permissions b
            WHERE a.id > b.id
              AND a.user_id = b.user_id
              AND a.permission_id = b.permission_id
              AND a.effect = b.effect
              AND (a.valid_from IS NOT DISTINCT FROM b.valid_from)
              AND (a.valid_until IS NOT DISTINCT FROM b.valid_until)
        ");

        Schema::table('user_permissions', function (Blueprint $table) {
            // Drop the loose lookup index we added earlier if it exists
            // (Standard Laravel dropIndex doesn't always handle custom names well if not specified, 
            // but we named it 'user_permissions_lookup_idx')
            try {
                $table->dropIndex('user_permissions_lookup_idx');
            } catch (\Exception $e) {}

            // 2. Add Composite Unique Constraint
            // This allows multiple intervals for the same permission, but prevents exact duplication.
            $table->unique(
                ['user_id', 'permission_id', 'effect', 'valid_from', 'valid_until'],
                'user_permissions_interval_unique'
            );

            // 3. Add Optimized Indices for Authorization Engine
            $table->index(['valid_from', 'valid_until'], 'user_permissions_temporal_idx');
            $table->index('effect', 'user_permissions_effect_idx');
        });
    }

    public function down(): void
    {
        Schema::table('user_permissions', function (Blueprint $table) {
            $table->dropIndex('user_permissions_effect_idx');
            $table->dropIndex('user_permissions_temporal_idx');
            $table->dropUnique('user_permissions_interval_unique');
            
            // Restore the loose lookup index
            $table->index(['user_id', 'permission_id'], 'user_permissions_lookup_idx');
        });
    }
};
