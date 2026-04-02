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
