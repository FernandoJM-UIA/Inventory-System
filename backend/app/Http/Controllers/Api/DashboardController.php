<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\AssetService;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    use ApiResponse;

    public function __construct(
        protected AssetService $assetService
    ) {}

    public function overview(Request $request): JsonResponse
    {
        $user = $request->user();

        // 1. Get the base scoped query
        $baseQuery = $this->assetService->scopedAssetsQuery($user);

        // 2. Perform aggregations using clones to avoid mutation
        $totalAssets = (clone $baseQuery)->count();
        $assignedAssets = (clone $baseQuery)->where('status', 'assigned')->count();
        $availableAssets = (clone $baseQuery)->where('status', 'available')->count();
        $maintenanceAssets = (clone $baseQuery)->where('status', 'maintenance')->count();
        $lostAssets = (clone $baseQuery)->where('status', 'lost')->count();

        // 3. Handle total_users based on roles
        $totalUsers = 1; // Default for employee (themselves)
        if ($user->hasPermission('user.view')) {
            $totalUsers = User::count();
        } elseif ($user->hasPermission('user.view.team')) {
            $totalUsers = User::where('manager_id', $user->id)->count() + 1; // Team + self
        }

        return $this->success([
            'total_assets' => $totalAssets,
            'assigned_assets' => $assignedAssets,
            'available_assets' => $availableAssets,
            'maintenance_assets' => $maintenanceAssets,
            'lost_assets' => $lostAssets,
            'total_users' => $totalUsers,
        ]);
    }
}
