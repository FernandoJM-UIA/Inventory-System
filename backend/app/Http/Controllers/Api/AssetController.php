<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Asset;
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
        $query = Asset::with(['category', 'location', 'unitOfMeasure']);

        // Check if user has ONLY 'asset.view.own'
        if ($request->user()->hasPermission('asset.view.own') && !$request->user()->hasPermission('asset.view')) {
            $query->whereHas('assignments', function ($q) use ($request) {
                $q->where('user_id', $request->user()->id)
                  ->whereNull('returned_at');
            });
        }

        $assets = $query->paginate(15);
        return $this->success(AssetResource::collection($assets)->response()->getData(true));
    }

    public function show(Request $request, Asset $asset): JsonResponse
    {
        // Enforce own-view limits
        if ($request->user()->hasPermission('asset.view.own') && !$request->user()->hasPermission('asset.view')) {
            $isAssigned = $asset->assignments()
                ->where('user_id', $request->user()->id)
                ->whereNull('returned_at')
                ->exists();
                
            if (!$isAssigned) {
                return $this->error('You do not have access to this asset.', 403);
            }
        }

        $asset->load(['category', 'location', 'unitOfMeasure', 'assignments.user', 'historyLogs']);
        return $this->success(new AssetResource($asset));
    }

    public function store(StoreAssetRequest $request): JsonResponse
    {
        $asset = $this->assetService->createAsset(
            $request->validated(), 
            $request->user()
        );

        $asset->load(['category', 'location', 'unitOfMeasure']);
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
            $assignment = $this->assetService->assignAsset(
                $asset,
                $assignee,
                $request->user(),
                $request->note,
                $request->return_deadline
            );

            return $this->success($assignment, 'Asset assigned successfully');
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

            return $this->success(null, 'Asset returned successfully');
        } catch (\InvalidArgumentException $e) {
            return $this->error($e->getMessage(), 422);
        } catch (\Exception $e) {
            return $this->error($e->getMessage(), 400);
        }
    }
}
