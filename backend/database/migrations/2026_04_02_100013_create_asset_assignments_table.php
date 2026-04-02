<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        Schema::create('asset_assignments', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            
            $table->uuid('asset_id');
            $table->foreign('asset_id')->references('id')->on('assets')->restrictOnDelete();
            
            $table->uuid('user_id');
            $table->foreign('user_id')->references('id')->on('users')->restrictOnDelete();
            
            $table->uuid('assigned_by');
            $table->foreign('assigned_by')->references('id')->on('users')->restrictOnDelete();
            
            $table->timestampTz('assigned_at')->default(DB::raw('CURRENT_TIMESTAMP'));
            $table->timestampTz('returned_at')->nullable();
            
            $table->text('notes')->nullable();
            
            $table->timestampsTz();
            
            $table->index('user_id');
            $table->index('assigned_at');
            $table->index('returned_at');
        });

        // 1. UNIQUE constraint for active assignments
        DB::statement('CREATE UNIQUE INDEX unique_active_asset_assignment ON asset_assignments (asset_id) WHERE returned_at IS NULL');

        // 2. Synchronize Asset Status Automatically via Trigger
        DB::unprepared("
            CREATE OR REPLACE FUNCTION sync_asset_status_on_assignment()
            RETURNS TRIGGER AS $$
            BEGIN
                IF (TG_OP = 'INSERT') THEN
                    UPDATE assets SET status = 'assigned' WHERE id = NEW.asset_id;
                ELSIF (TG_OP = 'UPDATE') THEN
                    IF NEW.returned_at IS NULL THEN
                        UPDATE assets SET status = 'assigned' WHERE id = NEW.asset_id;
                    ELSE
                        UPDATE assets SET status = 'available' WHERE id = NEW.asset_id;
                    END IF;
                END IF;
                RETURN NEW;
            END;
            $$ LANGUAGE plpgsql;
        ");

        DB::unprepared("
            CREATE TRIGGER trigger_sync_asset_status
            AFTER INSERT OR UPDATE ON asset_assignments
            FOR EACH ROW EXECUTE FUNCTION sync_asset_status_on_assignment();
        ");
    }

    public function down(): void {
        DB::unprepared("DROP TRIGGER IF EXISTS trigger_sync_asset_status ON asset_assignments");
        DB::unprepared("DROP FUNCTION IF EXISTS sync_asset_status_on_assignment()");
        Schema::dropIfExists('asset_assignments');
    }
};
