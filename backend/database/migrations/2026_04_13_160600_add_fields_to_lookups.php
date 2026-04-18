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
            $table->text('description')->nullable();
        });

        Schema::table('locations', function (Blueprint $table) {
            $table->text('description')->nullable();
        });

        Schema::table('levels', function (Blueprint $table) {
            $table->integer('level_number')->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('levels', function (Blueprint $table) {
            $table->dropColumn('level_number');
        });

        Schema::table('locations', function (Blueprint $table) {
            $table->dropColumn('description');
        });

        Schema::table('buildings', function (Blueprint $table) {
            $table->dropColumn('description');
        });
    }
};
