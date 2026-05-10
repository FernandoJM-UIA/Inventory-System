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
        // Since we are changing app timezone from UTC to America/Mexico_City (UTC-6),
        // we shift existing "nominal" timestamps by +6 hours so they represent the
        // same local time in the new timezone.
        
        \DB::statement("UPDATE user_permissions SET 
            valid_from = valid_from + interval '6 hours',
            valid_until = valid_until + interval '6 hours',
            created_at = created_at + interval '6 hours',
            updated_at = updated_at + interval '6 hours'");

        \DB::statement("UPDATE asset_assignments SET 
            assigned_at = assigned_at + interval '6 hours',
            returned_at = returned_at + interval '6 hours',
            return_deadline = return_deadline + interval '6 hours',
            created_at = created_at + interval '6 hours',
            updated_at = updated_at + interval '6 hours'");
            
        // We could shift other tables, but these are the most critical for business logic.
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        \DB::statement("UPDATE user_permissions SET 
            valid_from = valid_from - interval '6 hours',
            valid_until = valid_until - interval '6 hours',
            created_at = created_at - interval '6 hours',
            updated_at = updated_at - interval '6 hours'");

        \DB::statement("UPDATE asset_assignments SET 
            assigned_at = assigned_at - interval '6 hours',
            returned_at = returned_at - interval '6 hours',
            return_deadline = return_deadline - interval '6 hours',
            created_at = created_at - interval '6 hours',
            updated_at = updated_at - interval '6 hours'");
    }
};
