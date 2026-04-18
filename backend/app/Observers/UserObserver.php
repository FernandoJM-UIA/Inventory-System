<?php

namespace App\Observers;

use App\Models\User;
use App\Models\Asset;
use App\Models\AssetAssignment;
use Illuminate\Support\Facades\DB;

class UserObserver
{
    /**
     * Handle the User "deleting" event.
     * This fires immediately before soft-deletion.
     */
    public function deleting(User $user): void
    {
        DB::transaction(function () use ($user) { // Use transaction directly inline
            // 1. Find all active assignments for this user
            $activeAssignments = AssetAssignment::where('user_id', $user->id)
                ->whereNull('returned_at')
                ->get();

            if ($activeAssignments->isEmpty()) {
                return;
            }

            // 2. Extract asset IDs before we modify the assignments
            $assetIds = $activeAssignments->pluck('asset_id')->toArray();

            // 3. Close the assignments
            AssetAssignment::whereIn('id', $activeAssignments->pluck('id'))
                ->update([
                    'returned_at' => now(),
                    'notes'       => DB::raw("COALESCE(notes, '') || ' | Auto-returned: User deleted'"),
                ]);

            // 4. Reset asset status to available
            Asset::whereIn('id', $assetIds)->update(['status' => 'available']);
            
            // 5. Append history log
            $logs = array_map(fn($id) => [
                'id' => \Illuminate\Support\Str::uuid()->toString(),
                'asset_id' => $id,
                'performed_by' => $user->id, // Represent the user who triggered it (or system)
                'action' => 'status_changed',
                'notes' => 'Status changed from \'assigned\' to \'available\'. Auto-returned: User soft-deleted.',
                'created_at' => now(),
                'updated_at' => now(),
            ], $assetIds);
            
            \App\Models\AssetHistoryLog::insert($logs);
        });
    }
}
