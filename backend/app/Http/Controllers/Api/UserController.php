<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Http\Requests\User\StoreUserRequest;
use App\Http\Requests\User\UpdateUserRequest;
use App\Http\Resources\UserResource;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\DB;

class UserController extends Controller
{
    use ApiResponse;

    // ─── READ ───────────────────────────────────────────────────────────────

    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();
        $query = User::with(['department', 'building', 'level', 'manager']);

        if ($actor->hasPermission('user.view')) {
            // Admin / Auditor global read — no scope filter
        } elseif ($actor->hasPermission('user.view.team')) {
            // Supervisor: only direct reports + themselves
            $query->where(function ($q) use ($actor) {
                $q->where('manager_id', $actor->id)
                  ->orWhere('id', $actor->id);
            });
        } else {
            return $this->error('Forbidden', 403);
        }

        $users = $query->paginate(15);
        return $this->success(UserResource::collection($users)->response()->getData(true));
    }

    public function show(Request $request, User $user): JsonResponse
    {
        $actor = $request->user();

        if (!$actor->hasPermission('user.view')) {
            if ($actor->hasPermission('user.view.team')) {
                // Must be a direct report or self
                if ($user->manager_id !== $actor->id && $user->id !== $actor->id) {
                    return $this->error('Forbidden', 403);
                }
            } else {
                return $this->error('Forbidden', 403);
            }
        }

        $user->load(['department', 'building', 'level', 'manager', 'roles', 'directPermissions']);
        return $this->success(new UserResource($user));
    }

    // ─── CREATE ─────────────────────────────────────────────────────────────

    public function store(StoreUserRequest $request): JsonResponse
    {
        $actor = $request->user();
        $data  = $request->validated();

        // ── Supervisor creation scope ────────────────────────────────────────
        if ($actor->hasPermission('user.create') && !$actor->hasPermission('user.update')) {
            // Actor is a Supervisor (has user.create but not global user.update)

            // 1. Block privileged role creation (check BEFORE anything else)
            $requestedRole = strtolower($data['role'] ?? '');
            if (in_array($requestedRole, ['admin', 'supervisor'])) {
                return $this->error('Supervisors cannot create admin or supervisor accounts.', 403);
            }

            // 2. Force manager_id to the Supervisor regardless of payload
            $data['manager_id'] = $actor->id;
        }

        return DB::transaction(function () use ($data) {
            $data['password'] = Hash::make($data['password']);

            $user = User::create($data);
            $user->load(['department', 'building', 'level']);

            return $this->success(new UserResource($user), 'User created successfully', 201);
        });
    }

    // ─── UPDATE ─────────────────────────────────────────────────────────────

    public function update(UpdateUserRequest $request, User $user): JsonResponse
    {
        $actor = $request->user();

        // Global update — Admin only
        if ($actor->hasPermission('user.update')) {
            // Full access — allowed
        } elseif ($actor->hasPermission('user.update.team')) {
            // Supervisor: only their direct reports
            if ($user->manager_id !== $actor->id) {
                return $this->error(
                    'You can only update users within your team.',
                    403
                );
            }
        } else {
            return $this->error('Forbidden', 403);
        }

        return DB::transaction(function () use ($request, $user) {
            $data = $request->validated();

            if (!empty($data['password'])) {
                $data['password'] = Hash::make($data['password']);
            } else {
                unset($data['password']);
            }

            $user->update($data);
            $user->load(['department', 'building', 'level']);

            return $this->success(new UserResource($user), 'User updated successfully');
        });
    }

    // ─── DELETE ─────────────────────────────────────────────────────────────

    public function destroy(Request $request, User $user): JsonResponse
    {
        // Only users with user.delete permission may reach this (enforced in route middleware)
        // Extra guard: prevent self-deletion
        if ($user->id === $request->user()->id) {
            return $this->error('You cannot delete your own account.', 422);
        }

        $user->delete();
        return $this->success(null, 'User deleted successfully');
    }
}
