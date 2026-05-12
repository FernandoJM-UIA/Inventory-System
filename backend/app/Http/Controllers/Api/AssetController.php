<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Asset;
use App\Models\AssetHistoryLog;
use App\Models\User;
use App\Http\Requests\Asset\StoreAssetRequest;
use App\Http\Requests\Asset\UpdateAssetRequest;
use App\Http\Requests\Asset\ChangeAssetStatusRequest;
use App\Http\Requests\Media\UploadImageRequest;
use App\Http\Resources\AssetHistoryResource;
use App\Http\Resources\AssetResource;
use App\Services\AssetService;
use App\Services\MediaService;
use App\Services\UserPermissionService;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;

class AssetController extends Controller
{
    use ApiResponse;

    public function __construct(
        protected AssetService           $assetService,
        protected UserPermissionService  $permissionService
    ) {}

    // ─── GET /api/assets ───────────────────────────────────────────────────────

    public function index(Request $request): JsonResponse
    {
        $user  = $request->user();
        $query = $this->assetService->scopedAssetsQuery($user)
            ->with(['category', 'location', 'unitOfMeasure', 'assignments.user']);

        // ── Search & filter ─────────────────────────────────────────────
        if ($request->filled('search')) {
            $term = '%' . $request->search . '%';
            $query->where(function ($q) use ($term) {
                $q->where('name', 'ilike', $term)
                  ->orWhere('serial_number', 'ilike', $term)
                  ->orWhere('uia_number', 'ilike', $term);
            });
        }

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        if ($request->filled('category_id')) {
            $query->where('category_id', $request->category_id);
        }

        if ($request->filled('location_id')) {
            $query->where('location_id', $request->location_id);
        }

        if ($request->filled('assigned_to')) {
            $query->whereHas('assignments', function ($q) use ($request) {
                $q->where('user_id', $request->assigned_to)
                  ->whereNull('returned_at');
            });
        }

        $assets = $query->paginate(15);
        return $this->success(AssetResource::collection($assets)->response()->getData(true));
    }

    // ─── GET /api/assets/lookup?uia_number={uia_number} ──────────────────────

    public function lookup(Request $request): JsonResponse
    {
        $uiaNumber = $request->query('uia_number');

        if (empty($uiaNumber)) {
            return $this->error('uia_number query parameter is required.', 422);
        }

        // Find the asset globally (no scope) to detect "exists but restricted" vs "not found"
        $asset = Asset::where('uia_number', $uiaNumber)
            ->orWhere('serial_number', $uiaNumber)
            ->first();

        if (!$asset) {
            return $this->error('Asset not found.', 404);
        }

        // Now enforce visibility scope for the requesting user
        $user  = $request->user();
        $query = $this->assetService->scopedAssetsQuery($user)->where('id', $asset->id);

        if (!$query->exists()) {
            // Asset exists globally but is outside this user's scope
            return $this->error('You do not have permission to view this asset.', 403);
        }

        $asset->load(['category', 'location', 'unitOfMeasure', 'assignments.user']);
        return $this->success(new AssetResource($asset), 'Asset found');
    }

    // ─── GET /api/assets/{asset} ─────────────────────────────────────────────

    public function show(Request $request, Asset $asset): JsonResponse
    {
        $user = $request->user();

        if (!$user->hasPermission('asset.view')) {
            if ($user->hasPermission('asset.view.team')) {
                $teamIds = User::where('manager_id', $user->id)->pluck('id');
                $allowed = $asset->assignments()
                    ->whereIn('user_id', $teamIds)
                    ->whereNull('returned_at')
                    ->exists();
                if (!$allowed) {
                    return $this->error('You do not have access to this asset.', 403);
                }
            } elseif ($user->hasPermission('asset.view.own')) {
                $isAssigned = $asset->assignments()
                    ->where('user_id', $user->id)
                    ->whereNull('returned_at')
                    ->exists();
                if (!$isAssigned) {
                    return $this->error('You do not have access to this asset.', 403);
                }
            } else {
                return $this->error('Forbidden', 403);
            }
        }

        $asset->load(['category', 'location', 'unitOfMeasure', 'assignments.user', 'historyLogs.user', 'historyLogs.targetUser']);
        return $this->success(new AssetResource($asset));
    }

    // ─── POST /api/assets ────────────────────────────────────────────────────

    public function store(StoreAssetRequest $request): JsonResponse
    {
        $data = $request->validated();
        if ($request->hasFile('image') || (isset($data['image_url']) && empty($data['image_url']))) {
            unset($data['image_url']);
        }
        $asset = $this->assetService->createAsset($data, $request->user());
        
        if ($request->hasFile('image')) {
            $storedPath = app(\App\Services\MediaService::class)->store($request->file('image'), 'assets');
            $asset->update(['image_url' => $storedPath]);
        }

        $asset->refresh()->load(['category', 'location', 'unitOfMeasure']);
        return $this->success(new AssetResource($asset), 'Asset registered successfully', 201);
    }

    // ─── PUT /api/assets/{asset} ───────────────────────────────────────────────────

    public function update(UpdateAssetRequest $request, Asset $asset): JsonResponse
    {
        $actor = $request->user();

        // ── Scope enforcement (mirrors changeStatus logic) ────────────────────
        if (!$actor->hasPermission('asset.view')) {
            // Not an admin-class actor — check narrower scope
            if ($actor->hasPermission('asset.view.team')) {
                $teamIds = User::where('manager_id', $actor->id)->pluck('id');
                $allowed = $asset->assignments()
                    ->whereIn('user_id', $teamIds)
                    ->whereNull('returned_at')
                    ->exists();
                // Unassigned assets are visible to team-scoped actors
                $hasActive = $asset->assignments()->whereNull('returned_at')->exists();
                if ($hasActive && !$allowed) {
                    return $this->error('You can only update assets assigned to your team.', 403);
                }
            } elseif ($actor->hasPermission('asset.view.own')) {
                $isOwn = $asset->assignments()
                    ->where('user_id', $actor->id)
                    ->whereNull('returned_at')
                    ->exists();
                $hasActive = $asset->assignments()->whereNull('returned_at')->exists();
                if ($hasActive && !$isOwn) {
                    return $this->error('You can only update assets assigned to you.', 403);
                }
            }
        }

        $data = $request->validated();
        if ($request->hasFile('image') || (isset($data['image_url']) && empty($data['image_url']))) {
            unset($data['image_url']);
        }

        $asset = $this->assetService->updateAsset($asset, $data, $actor);

        if ($request->hasFile('image')) {
            $storedPath = app(\App\Services\MediaService::class)->store($request->file('image'), 'assets', $asset->image_url);
            $asset->update(['image_url' => $storedPath]);
        }

        $asset->load(['category', 'location', 'unitOfMeasure']);
        return $this->success(new AssetResource($asset), 'Asset updated successfully');
    }

    // ─── DELETE /api/assets/{asset} ──────────────────────────────────────────────

    public function destroy(Request $request, Asset $asset): JsonResponse
    {
        try {
            $this->assetService->deleteAsset($asset, $request->user());
            return $this->success(null, 'Asset deleted successfully');
        } catch (\InvalidArgumentException $e) {
            return $this->error($e->getMessage(), 422);
        }
    }

    // ─── POST /api/assets/bulk-status ──────────────────────────────────────────

    public function bulkStatus(\App\Http\Requests\Asset\BulkAssetStatusRequest $request): JsonResponse
    {
        $actor = $request->user();

        // Must have permission to change status
        if (!$actor->hasPermission('asset.change_status')) {
            return $this->error('Forbidden. You do not have permission to change asset status.', 403);
        }

        // Scope resolution (matching changeStatus)
        $meta            = $this->permissionService->getDirectPermissionMeta($actor, 'asset.change_status');
        $allowedStatuses = $meta['allowed_statuses'] ?? [];

        if ($meta['scope'] !== null) {
            $scope = $meta['scope'];
        } elseif ($actor->hasPermission('asset.view')) {
            $scope = 'all';
        } elseif ($actor->hasPermission('asset.view.team')) {
            $scope = 'team';
        } else {
            $scope = 'own';
        }

        $assignmentContext = [];
        if ($request->status === 'assigned') {
            $assignmentContext = [
                'assigned_to'     => $request->assigned_to_id,
                'return_deadline' => $request->return_deadline,
                'notes'           => $request->notes,
            ];
        }

        try {
            $bulkResult = $this->assetService->bulkChangeStatus(
                $request->asset_ids,
                $request->status,
                $actor,
                $request->notes,
                $scope,
                $allowedStatuses,
                $assignmentContext
            );

            return $this->success($bulkResult, 'Bulk operation completed');
        } catch (\Exception $e) {
            return $this->error('A critical system error occurred during bulk operation: ' . $e->getMessage(), 500);
        }
    }

    // ─── PUT /api/assets/{asset}/status ─────────────────────────────────────

    public function changeStatus(ChangeAssetStatusRequest $request, Asset $asset): JsonResponse
    {
        $actor = $request->user();

        // ── Scope resolution (priority order) ────────────────────────────────
        //
        // 1. Explicit direct-permission row (user_permissions.scope) → highest priority.
        //    This allows admin to override a specific user's scope at grant-time.
        //
        // 2. If no explicit row exists, infer from role-level asset-view capability:
        //    - asset.view       → 'all'   (admin-class: global visibility)
        //    - asset.view.team  → 'team'  (supervisor: team-scoped access)
        //    - (neither)        → 'own'   (employee-class: personal only)
        //
        // This design ensures supervisors get 'team' scope automatically from their
        // role without requiring a manual user_permissions row per supervisor.
        $meta            = $this->permissionService->getDirectPermissionMeta($actor, 'asset.change_status');
        $allowedStatuses = $meta['allowed_statuses'] ?? [];

        if ($meta['scope'] !== null) {
            // Explicit direct-permission scope takes precedence
            $scope = $meta['scope'];
        } elseif ($actor->hasPermission('asset.view')) {
            // Admin-class: unrestricted
            $scope = 'all';
        } elseif ($actor->hasPermission('asset.view.team')) {
            // Supervisor-class: team-scoped
            $scope = 'team';
        } else {
            // Default: own (employee, auditor, etc.)
            $scope = 'own';
        }

        // Build assignment context (only meaningful when status = 'assigned')
        $assignmentContext = [];
        if ($request->status === 'assigned') {
            $assignmentContext = [
                'assigned_to'     => $request->assigned_to,
                'return_deadline' => $request->return_deadline,
                'notes'           => $request->notes,
            ];
        }

        try {
            $this->assetService->changeStatus(
                $asset,
                $request->status,
                $actor,
                $request->notes,
                $scope,
                $allowedStatuses,
                $assignmentContext
            );

            $asset->refresh()->load(['category', 'location', 'unitOfMeasure', 'assignments.user']);
            return $this->success(new AssetResource($asset), 'Asset status updated successfully');
        } catch (\Illuminate\Auth\Access\AuthorizationException $e) {
            return $this->error($e->getMessage(), 403);
        } catch (\InvalidArgumentException $e) {
            return $this->error($e->getMessage(), 422);
        } catch (\Illuminate\Database\QueryException $e) {
            if ($e->getCode() === '23505') { // Postgres Unique Violation
                return $this->error('Concurrency Conflict: This asset already has an active assignment.', 409);
            }
            return $this->error('Database error occurred.', 500);
        } catch (\Exception $e) {
            return $this->error($e->getMessage(), 400);
        }
    }

    // ─── GET /api/assets/{asset}/history ─────────────────────────────────────

    public function history(Request $request, Asset $asset): JsonResponse
    {
        $user = $request->user();

        if (!$user->hasPermission('asset.view') && !$user->hasPermission('asset.history.view')) {
            if ($user->hasPermission('asset.view.team')) {
                $teamIds = User::where('manager_id', $user->id)->pluck('id');
                $allowed = $asset->assignments()->whereIn('user_id', $teamIds)->exists();
                if (!$allowed) {
                    return $this->error('You do not have access to this asset history.', 403);
                }
            } elseif ($user->hasPermission('asset.view.own') || $user->hasPermission('asset.history.view.own')) {
                $allowed = $asset->assignments()->where('user_id', $user->id)->exists();
                if (!$allowed) {
                    return $this->error('You do not have access to this asset history.', 403);
                }
            } else {
                return $this->error('Forbidden', 403);
            }
        }

        $logs = $asset->historyLogs()
            ->with(['asset:id,name', 'user:id,first_name,last_name,email', 'targetUser:id,first_name,last_name,email'])
            ->orderByDesc('created_at')
            ->get();

        return $this->success(
            AssetHistoryResource::collection($logs), 
            'Asset history retrieved successfully'
        );
    }

    // ─── GET /api/assets/{asset}/assignments ─────────────────────────────────

    public function assignments(Request $request, Asset $asset): JsonResponse
    {
        $user = $request->user();

        if (!$user->hasPermission('asset.view')) {
            if ($user->hasPermission('asset.view.team')) {
                $teamIds = User::where('manager_id', $user->id)->pluck('id');
                $allowed = $asset->assignments()->whereIn('user_id', $teamIds)->exists();
                if (!$allowed) {
                    return $this->error('You do not have access to this asset\'s assignments.', 403);
                }
            } elseif ($user->hasPermission('asset.view.own')) {
                $allowed = $asset->assignments()->where('user_id', $user->id)->exists();
                if (!$allowed) {
                    return $this->error('You do not have access to this asset\'s assignments.', 403);
                }
            } else {
                return $this->error('Forbidden', 403);
            }
        }

        $assignments = $asset->assignments()
            ->with(['user:id,first_name,last_name,email', 'assigner:id,first_name,last_name,email'])
            ->orderByDesc('created_at')
            ->paginate(15);

        $data = $assignments->through(fn($a) => [
            'id'              => $a->id,
            'assigned_at'     => $a->created_at?->toIso8601String(),
            'returned_at'     => $a->returned_at,
            'return_deadline' => $a->return_deadline,
            'notes'           => $a->notes,
            'is_active'       => $a->returned_at === null,
            'assigned_to'     => $a->relationLoaded('user') && $a->user ? [
                'id'        => $a->user->id,
                'full_name' => "{$a->user->first_name} {$a->user->last_name}",
                'email'     => $a->user->email,
            ] : null,
            'assigned_by'     => $a->relationLoaded('assigner') && $a->assigner ? [
                'id'        => $a->assigner->id,
                'full_name' => "{$a->assigner->first_name} {$a->assigner->last_name}",
            ] : null,
        ]);

        return $this->success($data->response()->getData(true));
    }

    // ─────────────────────────────────────────────────────────────────────
    // Phase 4.5C-A — Media Upload
    // POST /assets/{asset}/image
    // Middleware: permission:asset.update
    // ─────────────────────────────────────────────────────────────────────

    public function uploadImage(
        UploadImageRequest $request,
        Asset              $asset,
        MediaService       $media
    ): JsonResponse {
        // Resolve the existing stored path (only meaningful if it was stored by MediaService)
        $oldPath = $asset->image_url;
        if (!empty($oldPath) && (
            str_starts_with($oldPath, 'http://') || str_starts_with($oldPath, 'https://')
        )) {
            $oldPath = null; // Legacy / external URL — do not attempt to delete from storage
        }

        $storedPath = $media->store($request->file('image'), 'assets', $oldPath);

        $asset->update(['image_url' => $storedPath]);
        $asset->load(['category', 'location', 'unitOfMeasure', 'assignments.user']);

        return $this->success(
            new AssetResource($asset),
            'Asset image uploaded successfully.'
        );
    }
}
