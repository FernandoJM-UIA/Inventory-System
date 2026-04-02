<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void {
        // Create Status Enum at DB layer
        DB::statement("DROP TYPE IF EXISTS asset_status_enum CASCADE");
        DB::statement("CREATE TYPE asset_status_enum AS ENUM ('available', 'assigned', 'maintenance', 'lost', 'writtenOff')");

        Schema::create('assets', function (Blueprint $table) {
            $table->uuid('id')->primary()->default(DB::raw('gen_random_uuid()'));
            $table->string('name');
            $table->string('serial_number', 100)->nullable(); // Manually assigned via external
            $table->string('uia_number', 100)->unique();      // Manually assigned via external
            $table->text('image_url')->nullable();
            
            // Relational Fixed
            $table->uuid('category_id');
            $table->foreign('category_id')->references('id')->on('categories')->restrictOnDelete();
            
            $table->uuid('unit_of_measure_id');
            $table->foreign('unit_of_measure_id')->references('id')->on('units_of_measure')->restrictOnDelete();
            
            $table->uuid('location_id');
            $table->foreign('location_id')->references('id')->on('locations')->restrictOnDelete();
            

            $table->text('note')->nullable();
            
            $table->timestampsTz();
            $table->softDeletesTz();
            
            // Fast Filtering Indexes
            $table->index('location_id');
            $table->index('category_id');

            $table->index('deleted_at');
        });
        
        // Add Enum via Raw SQL
        DB::statement("ALTER TABLE assets ADD COLUMN status asset_status_enum DEFAULT 'available'");
        
        // Index the newly raw-added column
        Schema::table('assets', function (Blueprint $table) {
            $table->index('status');
        });
    }

    public function down(): void {
        Schema::dropIfExists('assets');
        DB::statement("DROP TYPE IF EXISTS asset_status_enum CASCADE");
    }
};
