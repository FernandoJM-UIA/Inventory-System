<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\User\GrantPermissionRequest;
use App\Http\Requests\User\RevokePermissionRequest;
use App\Models\User;
use App\Services\UserPermissionService;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class UserPermissionController extends Controller
{
    use ApiResponse;

    public function __construct(protected UserPermissionService $service) {}

    // ─── GET /api/users/{user}/permissions ──────────────────────────────────

    public function show(Request $request, User $user): JsonResponse
    {
        return $this->success(
            $this->service->getPermissions($user),
            'User permissions retrieved'
        );
    }

    // ─── POST /api/users/{user}/permissions ─────────────────────────────────
    // Accepts either a batch array or the legacy single-permission shape.

    public function grant(GrantPermissionRequest $request, User $user): JsonResponse
    {
        $permissions = $request->normalizedPermissions();

        $this->service->grantBatch($user, $permissions, $request->user());

        return $this->success(
            $this->service->getPermissions($user),
            count($permissions) > 1
                ? 'Permissions granted successfully'
                : 'Permission granted successfully'
        );
    }

    // ─── DELETE /api/users/{user}/permissions ────────────────────────────────

    public function revoke(RevokePermissionRequest $request, User $user): JsonResponse
    {
        $this->service->revoke($user, $request->permission_code);

        return $this->success(
            $this->service->getPermissions($user),
            'Permission revoked successfully'
        );
    }
}
