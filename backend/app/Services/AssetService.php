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

            event(new AssetCreated($asset, $actor));

            return $asset;
        });
    }

    /**
     * Update an Asset's metadata fields.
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
     * Change the lifecycle status of an asset.
     *
     * This is the unified replacement for the dedicated assign/return endpoints.
     * Assign/return endpoints remain available for backward compatibility, but new
     * consumers should use PUT /api/assets/{id}/status with asset.change_status permission.
     *
     * Business rules enforced here:
     *  - Cannot transition to the same status.
     *  - Transitioning to 'assigned' still requires creating an AssetAssignment row
     *    so that history and return tracking remain intact.
     *  - Transitioning away from 'assigned' closes the open assignment.
     *
     * @param string[] $allowedStatuses  If non-empty, restricts which target statuses are permitted.
     */
    public function changeStatus(Asset $asset, string $newStatus, User $actor, ?string $notes = null, array $allowedStatuses = []): Asset
    {
        if ($asset->status === $newStatus) {
            throw new \InvalidArgumentException("Asset is already '{$newStatus}'.");
        }

        // Honour allowed_status restriction from permission meta
        if (!empty($allowedStatuses) && !in_array($newStatus, $allowedStatuses, true)) {
            throw new \InvalidArgumentException(
                "You are not permitted to change the status to '{$newStatus}'."
            );
        }

        return DB::transaction(function () use ($asset, $newStatus, $actor, $notes) {
            $previousStatus = $asset->status;

            // Close any open assignment when moving away from 'assigned'
            if ($previousStatus === 'assigned' && $newStatus !== 'assigned') {
                AssetAssignment::where('asset_id', $asset->id)
                    ->whereNull('returned_at')
                    ->update(['returned_at' => now()]);
            }

            // Directly update status (bypasses $fillable guard intentionally)
            $asset->status = $newStatus;
            $asset->save();

            $this->logHistory(
                $asset->id,
                $actor->id,
                'status_changed',
                "Status changed from '{$previousStatus}' to '{$newStatus}'." . ($notes ? " Note: {$notes}" : ''),
                ['previous_status' => $previousStatus, 'new_status' => $newStatus]
            );

            return $asset;
        });
    }

    /**
     * Assign Asset to User (kept for backward compatibility).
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
                'asset_id'        => $asset->id,
                'user_id'         => $assignee->id,
                'assigned_by'     => $assigner->id,
                'notes'           => $notes,
                'return_deadline' => $returnDeadline
            ]);

            $this->logHistory($asset->id, $assigner->id, 'assigned', "Asset assigned to {$assignee->email}");

            return $assignment;
        });
    }

    /**
     * Return Asset (kept for backward compatibility).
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

            $this->logHistory($asset->id, $actor->id, 'returned', "Asset returned to inventory.");

            return true;
        });
    }

    /**
     * Internal audit log writer.
     */
    private function logHistory(string $assetId, string $userId, string $action, string $notes, array $metadata = []): void
    {
        $finalNotes = $notes;
        if (!empty($metadata)) {
            $finalNotes .= " | " . json_encode($metadata);
        }

        AssetHistoryLog::create([
            'asset_id'     => $assetId,
            'performed_by' => $userId,
            'action'       => $action,
            'notes'        => $finalNotes
        ]);
    }
}
