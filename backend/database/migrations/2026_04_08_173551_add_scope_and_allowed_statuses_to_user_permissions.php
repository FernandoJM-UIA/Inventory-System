<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void
    {
        // Create ENUM type for permission scope (idempotent)
        DB::statement("DROP TYPE IF EXISTS permission_scope CASCADE");
        DB::statement("CREATE TYPE permission_scope AS ENUM ('own', 'team', 'all')");

        Schema::table('user_permissions', function (Blueprint $table) {
            // JSON array of allowed status strings: ["available","assigned","maintenance"]
            // NULL means no restriction — all statuses are allowed
            $table->json('allowed_statuses')->nullable()->after('granted_by');
        });

        // Add scope column via raw SQL so we can use the new ENUM type
        DB::statement("ALTER TABLE user_permissions ADD COLUMN scope permission_scope NULL");
    }

    public function down(): void
    {
        Schema::table('user_permissions', function (Blueprint $table) {
            $table->dropColumn(['allowed_statuses']);
        });

        DB::statement("ALTER TABLE user_permissions DROP COLUMN IF EXISTS scope");
        DB::statement("DROP TYPE IF EXISTS permission_scope CASCADE");
    }
};
