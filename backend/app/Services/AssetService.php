<?php

namespace App\Services;

use App\Models\Asset;
use App\Models\AssetAssignment;
use App\Models\AssetHistoryLog;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use App\Events\AssetCreated;
use App\Events\AssetUpdated;
use App\Services\AssetStatusTransitionService;

class AssetService
{
    // ─────────────────────────────────────────────────────────────────────────
    // Public lifecycle operations
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Create a new Asset and log the creation.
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
     * Update Asset metadata fields and log changes.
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
                    'new' => $changes,
                ]);
                event(new AssetUpdated($asset, $actor));
            }

            return $asset;
        });
    }

    /**
     * Retrieve a base query builder for Assets scoped to the user's permissions.
     */
    public function scopedAssetsQuery(User $user): \Illuminate\Database\Eloquent\Builder
    {
        $query = Asset::query();

        if ($user->hasPermission('asset.view')) {
            // Admin-level: full visibility
        } elseif ($user->hasPermission('asset.view.team')) {
            $teamIds = User::where('manager_id', $user->id)->pluck('id');
            $query->whereHas('assignments', fn($q) =>
                $q->whereIn('user_id', $teamIds)->whereNull('returned_at')
            );
        } elseif ($user->hasPermission('asset.view.own')) {
            $query->whereHas('assignments', fn($q) =>
                $q->where('user_id', $user->id)->whereNull('returned_at')
            );
        } else {
            // No permissions: return nothing
            $query->whereRaw('1 = 0');
        }

        return $query;
    }

    /**
     * Context-aware, scope-enforced status transition.
     *
     * Rules for 'assigned' transitions:
     *  - assigned_to REQUIRED in $assignmentContext
     *  - If asset is already assigned:
     *      - same user → 422 (explicit same-user reassignment rejection)
     *      - different user → close current assignment, create new one
     *  - If asset is not assigned: create new assignment record
     *
     * Rules for leaving 'assigned':
     *  - Find the open assignment → set returned_at = now()
     *
     * Notes are ALWAYS persisted:
     *  - In the AssetHistoryLog
     *  - In the AssetAssignment record (when assigning)
     *
     * @param string      $newStatus         Target ENUM value
     * @param User        $actor             Authenticated user performing the change
     * @param string|null $notes             Optional free-text note (persisted in both log and assignment)
     * @param string      $scope             'own' | 'team' | 'all'  (default 'own')
     * @param array       $allowedStatuses   If non-empty, restricts which statuses may be set
     * @param array       $assignmentContext ['assigned_to', 'return_deadline', 'notes'] — used when assigning
     *
     * @throws \InvalidArgumentException                       → HTTP 422
     * @throws \Illuminate\Auth\Access\AuthorizationException  → HTTP 403
     */
    public function changeStatus(
        Asset   $asset,
        string  $newStatus,
        User    $actor,
        ?string $notes              = null,
        string  $scope              = 'own',
        array   $allowedStatuses    = [],
        array   $assignmentContext  = []
    ): Asset {
        // ── 1. No-op guard ────────────────────────────────────────────────
        if ($asset->status === $newStatus) {
            throw new \InvalidArgumentException("Asset is already '{$newStatus}'.");
        }

        // ── 1b. Business rule transition guard ────────────────────────────
        if (!AssetStatusTransitionService::isValidTransition($asset->status, $newStatus)) {
            throw new \InvalidArgumentException(
                AssetStatusTransitionService::invalidTransitionMessage($asset->status, $newStatus)
            );
        }

        // ── 2. allowed_statuses restriction ────────────────────────────────
        if (!empty($allowedStatuses) && !in_array($newStatus, $allowedStatuses, true)) {
            throw new \InvalidArgumentException(
                "You are not permitted to change the status to '{$newStatus}'."
            );
        }

        // ── 3. Assignment-specific pre-flight validation ───────────────────
        $assignee = null;
        if ($newStatus === 'assigned') {
            $assignee = $this->resolveAssignee($assignmentContext['assigned_to'] ?? null);
            $this->enforceAssigneeScopeGuard($assignee, $actor, $scope);

            // Detect duplicate same-user reassignment
            $existingActiveAssignment = AssetAssignment::where('asset_id', $asset->id)
                ->whereNull('returned_at')
                ->first();

            if ($existingActiveAssignment) {
                if ($existingActiveAssignment->user_id === $assignee->id) {
                    throw new \InvalidArgumentException(
                        "Asset is already assigned to this user. Return it first, or assign to a different user."
                    );
                }
                // Different user — will be handled inside the transaction (close + new)
            }
        }

        // ── 4. Scope enforcement on the asset itself ──────────────────────
        $this->enforceScope($asset, $actor, $scope, $newStatus, $assignmentContext['assigned_to'] ?? null);

        return DB::transaction(function () use ($asset, $newStatus, $actor, $notes, $assignmentContext, $assignee) {
            $previousStatus = $asset->status;

            // ── 5. Resolve note to persist (FormRequest notes take priority) ──
            // $notes comes from the request; assignmentContext['notes'] is the
            // same field forwarded from the controller — they are identical.
            // We persist $notes in both the history log and the assignment record.
            $persistedNote = $notes;

            // ── 6a. Close open assignment when leaving 'assigned' ─────────
            if ($previousStatus === 'assigned' && $newStatus !== 'assigned') {
                $assignmentResponse = AssetAssignment::where('asset_id', $asset->id)
                    ->whereNull('returned_at')
                    ->first();

                if ($assignmentResponse) {
                    $newNotes = $assignmentResponse->notes;
                    if ($persistedNote) {
                        $newNotes = $newNotes ? "{$newNotes} | Return note: {$persistedNote}" : "Return note: {$persistedNote}";
                    }
                    $assignmentResponse->update([
                        'returned_at' => now(),
                        'notes' => $newNotes,
                    ]);
                }
            }

            // ── 6b. Close previous assignment on reassignment (different user)
            if ($newStatus === 'assigned' && $previousStatus === 'assigned') {
                $assignmentResponse = AssetAssignment::where('asset_id', $asset->id)
                    ->whereNull('returned_at')
                    ->first();

                if ($assignmentResponse) {
                    $newNotes = $assignmentResponse->notes;
                    $newNotes = $newNotes ? "{$newNotes} | Auto-closed for reassignment" : "Auto-closed for reassignment";
                    $assignmentResponse->update([
                        'returned_at' => now(),
                        'notes' => $newNotes,
                    ]);
                }
            }

            // ── 7. Create new AssetAssignment when transitioning → assigned ─
            if ($newStatus === 'assigned') {
                $assigneeId      = $assignmentContext['assigned_to'];
                $returnDeadline  = $assignmentContext['return_deadline'] ?? null;

                AssetAssignment::create([
                    'asset_id'        => $asset->id,
                    'user_id'         => $assigneeId,
                    'assigned_by'     => $actor->id,
                    'return_deadline' => $returnDeadline,
                    'notes'           => $persistedNote,   // ← notes persisted here
                ]);
            }

            // ── 8. Persist status ─────────────────────────────────────────
            $asset->status = $newStatus;
            $asset->save();

            // ── 9. Audit log ──────────────────────────────────────────────
            $this->logHistory(
                $asset->id,
                $actor->id,
                'status_changed',
                $this->buildHistoryNote($previousStatus, $newStatus, $notes, $assignmentContext),
                [
                    'previous_status' => $previousStatus,
                    'new_status'      => $newStatus,
                    'assigned_to_id'  => $assignmentContext['assigned_to'] ?? null,
                    'assigned_to_name'=> $assignee ? "{$assignee->first_name} {$assignee->last_name}" : null,
                ]
            );

            return $asset;
        });
    }

    /**
     * Bulk update status for multiple assets with partial success support.
     *
     * @param array $assetIds
     * @param string $status
     * @param User $actor
     * @param string|null $notes
     * @param string $scope
     * @param array $allowedStatuses
     * @param array $assignmentContext
     * @return array Detailed results of the bulk operation
     */
    public function bulkChangeStatus(
        array $assetIds,
        string $status,
        User $actor,
        ?string $notes,
        string $scope = 'own',
        array $allowedStatuses = [],
        array $assignmentContext = []
    ): array {
        // Fetch ALL requested assets to check existence and scope later, but do not fail globally if some are missing.
        $assets = Asset::whereIn('id', $assetIds)->get()->keyBy('id');
        $scopedAssets = $this->scopedAssetsQuery($actor)->whereIn('id', $assetIds)->pluck('id')->toArray();

        $results = [];
        $processedCount = 0;
        $failedCount = 0;

        foreach ($assetIds as $assetId) {
            $asset = $assets->get($assetId);

            if (!$asset) {
                $results[] = [
                    'asset_id' => $assetId,
                    'status'   => 'failed',
                    'reason'   => 'Asset not found.'
                ];
                $failedCount++;
                continue;
            }

            if (!in_array($assetId, $scopedAssets, true)) {
                $results[] = [
                    'asset_id' => $assetId,
                    'status'   => 'failed',
                    'reason'   => 'You do not have permission to modify this asset.'
                ];
                $failedCount++;
                continue;
            }

            try {
                // AssetService::changeStatus automatically handles scoping, existing assignments, and history logs
                // Note: changeStatus wraps its own operations in a transaction for the SINGLE asset.
                $this->changeStatus(
                    $asset,
                    $status,
                    $actor,
                    $notes,
                    $scope,
                    $allowedStatuses,
                    $assignmentContext
                );

                $results[] = [
                    'asset_id' => $assetId,
                    'status'   => 'success'
                ];
                $processedCount++;
            } catch (\InvalidArgumentException $e) {
                $results[] = [
                    'asset_id' => $assetId,
                    'status'   => 'failed',
                    'reason'   => $e->getMessage()
                ];
                $failedCount++;
            } catch (\Illuminate\Auth\Access\AuthorizationException $e) {
                $results[] = [
                    'asset_id' => $assetId,
                    'status'   => 'failed',
                    'reason'   => $e->getMessage()
                ];
                $failedCount++;
            } catch (\Illuminate\Database\QueryException $e) {
                if ($e->getCode() === '23505') { // Postgres Unique Violation
                    $results[] = [
                        'asset_id' => $assetId,
                        'status'   => 'failed',
                        'reason'   => 'Concurrency Conflict: This asset already has an active assignment.'
                    ];
                } else {
                    $results[] = [
                        'asset_id' => $assetId,
                        'status'   => 'failed',
                        'reason'   => 'Database error occurred.'
                    ];
                }
                $failedCount++;
            } catch (\Exception $e) {
                $results[] = [
                    'asset_id' => $assetId,
                    'status'   => 'failed',
                    'reason'   => 'An unexpected error occurred.'
                ];
                $failedCount++;
            }
        }

        return [
            'total'     => count($assetIds),
            'processed' => $processedCount,
            'failed'    => $failedCount,
            'results'   => $results
        ];
    }

    /**
     * Delete an asset with safety guards.
     *
     * @param Asset $asset
     * @param User $actor
     * @throws \InvalidArgumentException if asset has active assignments.
     */
    public function deleteAsset(Asset $asset, User $actor): void
    {
        $hasActiveAssignment = $asset->assignments()->whereNull('returned_at')->exists();

        if ($hasActiveAssignment) {
            throw new \InvalidArgumentException("Cannot delete asset. It is currently assigned. Return the asset first.");
        }

        DB::transaction(function () use ($asset, $actor) {
            // Log deletion
            $this->logHistory($asset->id, $actor->id, 'deleted', 'Asset soft deleted by user.');
            $asset->delete();
        });
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Private helpers
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Resolve and validate the assignee User from a UUID.
     */
    private function resolveAssignee(?string $assigneeId): User
    {
        if (!$assigneeId) {
            throw new \InvalidArgumentException('assigned_to is required when assigning an asset.');
        }

        $user = User::find($assigneeId);
        if (!$user) {
            throw new \InvalidArgumentException("Assignee user '{$assigneeId}' not found.");
        }

        return $user;
    }

    /**
     * Enforce that the target assignee is reachable under the actor's scope.
     *
     * 'all'  → any user is reachable.
     * 'team' → assignee must be a direct report of the actor (manager_id = actor.id).
     * 'own'  → assignee must be the actor themselves.
     */
    private function enforceAssigneeScopeGuard(User $assignee, User $actor, string $scope): void
    {
        if ($scope === 'all') {
            return;
        }

        if ($scope === 'team') {
            if ($assignee->manager_id !== $actor->id) {
                throw new \Illuminate\Auth\Access\AuthorizationException(
                    "You can only assign assets to members of your team."
                );
            }
            return;
        }

        // 'own' — can only self-assign
        if ($assignee->id !== $actor->id) {
            throw new \Illuminate\Auth\Access\AuthorizationException(
                "You can only assign assets to yourself under the 'own' scope."
            );
        }
    }

    /**
     * Scope enforcement on the asset (who is allowed to act on it).
     *
     * 'all'  → always passes.
     * 'team' → asset must be currently assigned to a direct report (or unassigned).
     * 'own'  → asset must be currently assigned to the actor (or unassigned).
     *
     * Special case: when newStatus='assigned' AND the asset is currently assigned
     * to a different user, we need to allow the scope check to pass so the
     * reassignment logic can close the old assignment. The assignee scope guard
     * already verified the assignee is in scope; the asset-level check is
     * bypassed for reassignment to avoid double-rejection.
     */
    private function enforceScope(Asset $asset, User $actor, string $scope, string $newStatus = '', ?string $newAssigneeId = null): void
    {
        if ($scope === 'all') {
            return;
        }

        $hasActiveAssignments = $asset->assignments()->whereNull('returned_at')->exists();

        if (!$hasActiveAssignments) {
            // Unassigned assets are always reachable regardless of scope
            return;
        }

        if ($scope === 'team') {
            $teamIds = User::where('manager_id', $actor->id)->pluck('id');
            $allowed = $asset->assignments()
                ->whereIn('user_id', $teamIds)
                ->whereNull('returned_at')
                ->exists();

            if (!$allowed) {
                throw new \Illuminate\Auth\Access\AuthorizationException(
                    "You can only change the status of assets assigned to your team."
                );
            }
            return;
        }

        // Default: 'own'
        $assigned = $asset->assignments()
            ->where('user_id', $actor->id)
            ->whereNull('returned_at')
            ->exists();

        if (!$assigned) {
            throw new \Illuminate\Auth\Access\AuthorizationException(
                "You can only change the status of assets assigned to you."
            );
        }
    }

    /**
     * Build a consistent human-readable history note.
     */
    private function buildHistoryNote(
        ?string $from,
        string  $to,
        ?string $notes,
        array   $ctx
    ): string {
        $from = $from ?? 'available';
        $msg = "Status changed from '{$from}' to '{$to}'.";

        if ($to === 'assigned' && !empty($ctx['assigned_to'])) {
            $assigneeEmail = optional(User::find($ctx['assigned_to']))->email ?? $ctx['assigned_to'];
            $msg .= " Assigned to: {$assigneeEmail}.";
        }

        if ($notes) {
            $msg .= " Note: {$notes}";
        }

        return $msg;
    }

    /**
     * Internal audit log writer.
     */
    private function logHistory(
        string $assetId,
        string $userId,
        string $action,
        ?string $notes = null,
        array  $metadata = []
    ): void {
        AssetHistoryLog::create([
            'asset_id'     => $assetId,
            'performed_by' => $userId,
            'action'       => $action,
            'notes'        => $notes,      // Pure user note
            'metadata'     => $metadata,   // Structured JSON
        ]);
    }
}
