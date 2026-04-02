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
