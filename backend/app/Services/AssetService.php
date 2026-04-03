<?php

namespace App\Services;

use App\Models\Asset;
use App\Models\AssetAssignment;
use App\Models\AssetHistoryLog;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use App\Events\AssetCreated;
use App\Events\AssetUpdated;

class AssetService
{
    /**
     * Create a new Asset
     */
    public function createAsset(array $data, User $actor): Asset
    {
        return DB::transaction(function () use ($data, $actor) {
            $asset = Asset::create($data);

            $this->logHistory($asset->id, $actor->id, 'created', 'Asset registered into inventory.');

            // Dispatch event for notifications/listeners
            event(new AssetCreated($asset, $actor));

            return $asset;
        });
    }

    /**
     * Update an Asset
     */
    public function updateAsset(Asset $asset, array $data, User $actor): Asset
    {
        return DB::transaction(function () use ($asset, $data, $actor) {
            $oldData = $asset->only(array_keys($data));
            $asset->update($data);

            if ($asset->wasChanged()) {
                $changes = $asset->getChanges();
                $this->logHistory($asset->id, $actor->id, 'updated', 'Asset details updated.', [
                    'old' => $oldData,
                    'new' => $changes
                ]);

                event(new AssetUpdated($asset, $actor));
            }

            return $asset;
        });
    }

    /**
     * Assign Asset to User
     */
    public function assignAsset(Asset $asset, User $assignee, User $assigner, ?string $notes = null, ?string $returnDeadline = null): AssetAssignment
    {
        if ($asset->status === 'assigned') {
            throw new \InvalidArgumentException("Asset is already assigned.");
        }
        
        if ($asset->status !== 'available') {
            throw new \InvalidArgumentException("Asset is not available for assignment. Currently: {$asset->status}");
        }

        return DB::transaction(function () use ($asset, $assignee, $assigner, $notes, $returnDeadline) {
            $assignment = AssetAssignment::create([
                'asset_id' => $asset->id,
                'user_id' => $assignee->id,
                'assigned_by' => $assigner->id,
                'notes' => $notes,
                'return_deadline' => $returnDeadline
            ]);

            // Database trigger 'sync_asset_status_on_assignment' automatically makes the asset 'assigned'.
            // But we log it anyway manually in application layer history logs.
            $this->logHistory($asset->id, $assigner->id, 'assigned', "Asset assigned to {$assignee->email}");

            return $assignment;
        });
    }

    /**
     * Return Asset
     */
    public function returnAsset(Asset $asset, User $actor, ?string $notes = null): bool
    {
        if ($asset->status === 'available') {
            throw new \InvalidArgumentException("Asset is already available. It cannot be returned.");
        }

        if ($asset->status !== 'assigned') {
            throw new \InvalidArgumentException("Asset is not currently assigned.");
        }

        return DB::transaction(function () use ($asset, $actor, $notes) {
            $activeAssignment = AssetAssignment::where('asset_id', $asset->id)
                ->whereNull('returned_at')
                ->first();

            if ($activeAssignment) {
                $activeAssignment->update([
                    'returned_at' => now(),
                    'notes' => $notes ? $activeAssignment->notes . " | Return Note: " . $notes : $activeAssignment->notes
                ]);
            }

            // DB Trigger syncs asset status back to 'available'
            $this->logHistory($asset->id, $actor->id, 'returned', "Asset returned to inventory.");

            return true;
        });
    }

    /**
     * Internal method to securely log states into history tables.
     */
    private function logHistory(string $assetId, string $userId, string $action, string $notes, array $metadata = []): void
    {
        // Incorporate metadata into notes if present since metadata column doesn't exist
        $finalNotes = $notes;
        if (!empty($metadata)) {
            $finalNotes .= " | " . json_encode($metadata);
        }

        AssetHistoryLog::create([
            'asset_id' => $assetId,
            'performed_by' => $userId,
            'action' => $action,
            'notes' => $finalNotes
        ]);
    }
}
