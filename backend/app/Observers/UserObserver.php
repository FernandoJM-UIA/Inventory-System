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

            // 3. Close the assignments and Update assets
            // Note: We use a loop to ensure we can log history with metadata correctly
            foreach ($activeAssignments as $assignment) {
                $asset = $assignment->asset;
                if (!$asset) continue;

                $previousStatus = $asset->status;
                $newStatus = 'available';

                // Update Assignment
                $assignment->update([
                    'returned_at' => now(),
                    'notes' => ($assignment->notes ? $assignment->notes . ' | ' : '') . 'Auto-returned: User soft-deleted',
                ]);

                // Update Asset
                $asset->update(['status' => $newStatus]);

                // Log History (Standard Format)
                \App\Models\AssetHistoryLog::create([
                    'asset_id' => $asset->id,
                    'performed_by' => null, // System action
                    'action' => 'status_changed',
                    'notes' => "Status changed from '{$previousStatus}' to '{$newStatus}'. Auto-returned: User soft-deleted. | " . json_encode([
                        'previous_status' => $previousStatus,
                        'new_status'      => $newStatus,
                        'assigned_to'     => $user->id,
                        'notes'           => 'Auto-returned: User soft-deleted',
                    ]),
                ]);
            }
        });
    }
}
