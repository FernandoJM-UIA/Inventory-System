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
        Schema::table('buildings', function (Blueprint $table) {
            $table->dropColumn(['description']);
        });

        Schema::table('locations', function (Blueprint $table) {
            $table->dropColumn(['description']);
            $table->dropForeign(['level_id']);
            $table->dropColumn('level_id');
            $table->uuid('building_id')->nullable();
            $table->foreign('building_id')->references('id')->on('buildings')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('locations', function (Blueprint $table) {
            $table->dropForeign(['building_id']);
            $table->dropColumn('building_id');
            $table->uuid('level_id')->nullable();
            $table->foreign('level_id')->references('id')->on('levels')->restrictOnDelete();
            $table->text('description')->nullable();
        });

        Schema::table('buildings', function (Blueprint $table) {
            $table->text('description')->nullable();
        });
    }
};
