<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreAssetRequest;
use App\Services\AssetService;
use Illuminate\Http\JsonResponse;

class AssetController extends Controller
{
    protected $assetService;

    public function __construct(AssetService $assetService)
    {
        $this->assetService = $assetService;
    }

    /**
     * Store a newly created asset in storage.
     */
    public function store(StoreAssetRequest $request): JsonResponse
    {
        $asset = $this->assetService->create($request->validated());

        return response()->json($asset, 201);
    }
}
