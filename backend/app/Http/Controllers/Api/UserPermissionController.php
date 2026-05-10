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
    //
    // Scope rules:
    //   Admin           → any user
    //   Supervisor      → only team members (manager_id = actor.id) + self
    //   Others          → only themselves
    //
    public function show(Request $request, User $user): JsonResponse
    {
        $actor = $request->user();

        if (!$this->canViewPermissions($actor, $user)) {
            return $this->error('You are not authorized to view permissions for this user.', 403);
        }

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
        $this->service->revoke($user, $request->permission_code, $request->permission_id);

        return $this->success(
            $this->service->getPermissions($user),
            'Permission revoked successfully'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Private helper
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Determine whether $actor is allowed to view $target's permissions.
     *
     * Scope matrix:
     *   user.view               → any user (global admin)
     *   user.view.permissions   → any user (permission management capability; backward-compatible)
     *   user.view.team          → team only (supervisor without global view rights)
     *   Others                  → self only
     *
     * Note: Supervisor receives BOTH user.view.team AND user.view.permissions from the seeder.
     *       When viewing permissions, we restrict them to team scope because they do NOT have
     *       user.view (global user visibility). The restriction order matters:
     *         1st: check user.view (no restriction)
     *         2nd: check user.view.team (restrict to team — supervisor path)
     *         3rd: check user.view.permissions alone (full access for admin-role users
     *              who only have the permission-management capability)
     */
    private function canViewPermissions(User $actor, User $target): bool
    {
        // Global admin: unrestricted
        if ($actor->hasPermission('user.view')) {
            return true;
        }

        // Supervisor: has user.view.team (but NOT user.view) — restrict to team
        // The supervisor also has user.view.permissions, checked AFTER this so team scope wins.
        if ($actor->hasPermission('user.view.team')) {
            return $target->id === $actor->id
                || $target->manager_id === $actor->id;
        }

        // Admin without user.view.team (non-supervisor admin): full access via user.view.permissions
        if ($actor->hasPermission('user.view.permissions')) {
            return true;
        }

        // Everyone else: self only
        return $target->id === $actor->id;
    }
}
