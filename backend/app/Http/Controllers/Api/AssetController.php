<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Asset;
use App\Models\AssetHistoryLog;
use App\Models\User;
use App\Http\Requests\Asset\StoreAssetRequest;
use App\Http\Requests\Asset\UpdateAssetRequest;
use App\Http\Requests\Asset\AssignAssetRequest;
use App\Http\Resources\AssetResource;
use App\Services\AssetService;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;

class AssetController extends Controller
{
    use ApiResponse;

    protected $assetService;

    public function __construct(AssetService $assetService)
    {
        $this->assetService = $assetService;
    }

    public function index(Request $request): JsonResponse
    {
        $user  = $request->user();
        $query = Asset::with(['category', 'location', 'unitOfMeasure']);

        if ($user->hasPermission('asset.view')) {
            // Admin-level: full visibility — no filter applied
        } elseif ($user->hasPermission('asset.view.team')) {
            // Supervisor: assets currently assigned to their direct reports
            $teamIds = User::where('manager_id', $user->id)->pluck('id');
            $query->whereHas('assignments', function ($q) use ($teamIds) {
                $q->whereIn('user_id', $teamIds)->whereNull('returned_at');
            });
        } elseif ($user->hasPermission('asset.view.own')) {
            // Employee / Auditor: only their own assigned assets
            $query->whereHas('assignments', function ($q) use ($user) {
                $q->where('user_id', $user->id)->whereNull('returned_at');
            });
        }

        $assets = $query->paginate(15);
        return $this->success(AssetResource::collection($assets)->response()->getData(true));
    }

    public function show(Request $request, Asset $asset): JsonResponse
    {
        $user = $request->user();

        if (!$user->hasPermission('asset.view')) {
            if ($user->hasPermission('asset.view.team')) {
                // Supervisor: asset must be assigned to one of their team members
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

        $asset->load(['category', 'location', 'unitOfMeasure', 'assignments.user', 'historyLogs.user']);
        return $this->success(new AssetResource($asset));
    }

    public function store(StoreAssetRequest $request): JsonResponse
    {
        $asset = $this->assetService->createAsset(
            $request->validated(),
            $request->user()
        );

        // Refresh to pull DB defaults (e.g., status = 'available') before serialization
        $asset->refresh()->load(['category', 'location', 'unitOfMeasure']);
        return $this->success(new AssetResource($asset), 'Asset registered successfully', 201);
    }

    public function update(UpdateAssetRequest $request, Asset $asset): JsonResponse
    {
        $asset = $this->assetService->updateAsset(
            $asset,
            $request->validated(),
            $request->user()
        );

        $asset->load(['category', 'location', 'unitOfMeasure']);
        return $this->success(new AssetResource($asset), 'Asset updated successfully');
    }

    public function assign(AssignAssetRequest $request, Asset $asset): JsonResponse
    {
        try {
            $assignee = User::findOrFail($request->user_id);
            $this->assetService->assignAsset(
                $asset,
                $assignee,
                $request->user(),
                $request->note,
                $request->return_deadline
            );

            // Return fresh asset state with active assignment embedded
            $asset->refresh()->load(['category', 'location', 'unitOfMeasure', 'assignments.user']);
            return $this->success(new AssetResource($asset), 'Asset assigned successfully');
        } catch (\InvalidArgumentException $e) {
            return $this->error($e->getMessage(), 422);
        } catch (\Exception $e) {
            return $this->error($e->getMessage(), 400);
        }
    }

    public function return(Request $request, Asset $asset): JsonResponse
    {
        $request->validate([
            'notes' => 'nullable|string'
        ]);

        try {
            $this->assetService->returnAsset(
                $asset,
                $request->user(),
                $request->notes
            );

            // Return updated asset state (DB trigger restores status to 'available')
            $asset->refresh()->load(['category', 'location', 'unitOfMeasure']);
            return $this->success(new AssetResource($asset), 'Asset returned successfully');
        } catch (\InvalidArgumentException $e) {
            return $this->error($e->getMessage(), 422);
        } catch (\Exception $e) {
            return $this->error($e->getMessage(), 400);
        }
    }

    public function history(Request $request, Asset $asset): JsonResponse
    {
        $user = $request->user();

        // Apply same visibility scoping as show()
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
            ->with('user:id,first_name,last_name,email')
            ->orderByDesc('created_at')
            ->get()
            ->map(fn ($log) => [
                'action'       => $log->action,
                'notes'        => $log->notes,
                'performed_by' => $log->user ? [
                    'id'    => $log->user->id,
                    'name'  => "{$log->user->first_name} {$log->user->last_name}",
                    'email' => $log->user->email,
                ] : null,
                'timestamp'    => $log->created_at,
            ]);

        return $this->success($logs, 'Asset history retrieved successfully');
    }
}
