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
