<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('asset_history_logs', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            
            $table->uuid('asset_id');
            $table->foreign('asset_id')->references('id')->on('assets')->cascadeOnDelete();
            
            $table->string('action', 50);
            
            $table->uuid('performed_by');
            $table->foreign('performed_by')->references('id')->on('users')->restrictOnDelete();
            
            $table->uuid('target_user')->nullable();
            $table->foreign('target_user')->references('id')->on('users')->restrictOnDelete();
            
            $table->text('notes')->nullable();
            
            // Default current timestamp at DB level
            $table->timestampTz('created_at')->default(DB::raw('CURRENT_TIMESTAMP'));
            
            $table->index(['asset_id', 'created_at']);
            $table->index('created_at');
        });
    }

    public function down(): void {
        Schema::dropIfExists('asset_history_logs');
    }
};
