<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // Find logs where assigned_to_name is 'Unknown User' inside the metadata JSON
        // and update the JSON to remove or set that key to null.
        
        $logs = DB::table('asset_history_logs')->get();
        
        foreach ($logs as $log) {
            $metadata = json_decode($log->metadata, true);
            if (is_array($metadata) && isset($metadata['assigned_to_name']) && $metadata['assigned_to_name'] === 'Unknown User') {
                $metadata['assigned_to_name'] = null;
                DB::table('asset_history_logs')
                    ->where('id', $log->id)
                    ->update(['metadata' => json_encode($metadata)]);
            }
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // Cannot reliably reverse this operation
    }
};
