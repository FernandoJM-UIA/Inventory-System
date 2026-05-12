<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Http\Requests\User\StoreUserRequest;
use App\Http\Requests\User\UpdateUserRequest;
use App\Http\Requests\Media\UploadImageRequest;
use App\Http\Resources\UserResource;
use App\Services\MediaService;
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
        $query = User::with(['department', 'manager', 'roles']);

        if ($actor->hasPermission('user.view')) {
            // Admin / Auditor global read
        } elseif ($actor->hasPermission('user.view.team')) {
            $query->where(function ($q) use ($actor) {
                $q->where('manager_id', $actor->id)
                  ->orWhere('id', $actor->id);
            });
        } else {
            return $this->error('Forbidden', 403);
        }

        // Search filter
        if ($request->filled('search')) {
            $term = '%' . $request->search . '%';
            $query->where(function ($q) use ($term) {
                $q->where('first_name', 'ilike', $term)
                  ->orWhere('last_name', 'ilike', $term)
                  ->orWhere('email', 'ilike', $term)
                  ->orWhere('employee_number', 'ilike', $term);
            });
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

        return DB::transaction(function () use ($data, $request) {
            $data['password'] = Hash::make($data['password']);

            if ($request->hasFile('image') || (isset($data['profile_image_url']) && empty($data['profile_image_url']))) {
                unset($data['profile_image_url']);
            }

            $user = User::create($data);

            // ── Role Assignment ──────────────────────────────────────────────
            // Default to 'employee' if no role is provided
            $roleName = strtolower($data['role'] ?? 'employee');
            $role = \App\Models\Role::where('name', $roleName)->first();
            
            if ($role) {
                $user->roles()->attach($role->id);
            }

            if ($request->hasFile('image')) {
                $storedPath = app(\App\Services\MediaService::class)->store($request->file('image'), 'users');
                $user->update(['profile_image_url' => $storedPath]);
            }

            $user->load(['department', 'manager', 'roles']);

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

            // Prevent clearing profile_image_url if not explicitly intended
            if ($request->hasFile('image') || (isset($data['profile_image_url']) && empty($data['profile_image_url']))) {
                unset($data['profile_image_url']);
            }

            if (!empty($data['password'])) {
                $data['password'] = Hash::make($data['password']);
            } else {
                unset($data['password']);
            }

            $user->update($data);

            if (!empty($data['role'])) {
                $roleName = strtolower($data['role']);
                $role = \App\Models\Role::where('name', $roleName)->first();
                if ($role) {
                    $user->roles()->sync([$role->id]);
                }
            }

            if ($request->hasFile('image')) {
                $storedPath = app(\App\Services\MediaService::class)->store($request->file('image'), 'users', $user->profile_image_url);
                $user->update(['profile_image_url' => $storedPath]);
            }

            $user->load(['department', 'manager', 'roles']);

            return $this->success(new UserResource($user), 'User updated successfully');
        });
    }

    // ─── DELETE ─────────────────────────────────────────────────────────────

    public function destroy(Request $request, User $user): JsonResponse
    {
        if ($user->id === $request->user()->id) {
            return $this->error('You cannot delete your own account.', 422);
        }

        $user->delete();
        return $this->success(null, 'User deleted successfully');
    }

    // ─── ASSETS ─────────────────────────────────────────────────────────────

    /**
     * GET /api/users/{user}/assets
     * Returns all assets currently or historically assigned to a user.
     * RBAC: admin sees any user, supervisor sees team, others see self.
     */
    public function assets(Request $request, User $user): JsonResponse
    {
        $actor = $request->user();

        // Scope check
        if (!$actor->hasPermission('user.view')) {
            if ($actor->hasPermission('user.view.team')) {
                if ($user->manager_id !== $actor->id && $user->id !== $actor->id) {
                    return $this->error('Forbidden', 403);
                }
            } else {
                // Own: can only see own assets
                if ($user->id !== $actor->id) {
                    return $this->error('Forbidden', 403);
                }
            }
        }

        $assignments = $user->assignments()
            ->with(['asset.category', 'asset.location', 'asset.unitOfMeasure'])
            ->orderByDesc('created_at')
            ->paginate(15);

        $data = $assignments->through(fn($a) => [
            'assignment_id'   => $a->id,
            'assigned_at'     => $a->created_at?->toIso8601String(),
            'returned_at'     => $a->returned_at,
            'return_deadline' => $a->return_deadline,
            'notes'           => $a->notes,
            'is_active'       => $a->returned_at === null,
            'asset'           => $a->asset ? [
                'id'          => $a->asset->id,
                'name'        => $a->asset->name,
                'uia_number'  => $a->asset->uia_number,
                'status'      => $a->asset->status,
                'category'    => $a->asset->category ? ['id' => $a->asset->category->id, 'name' => $a->asset->category->name] : null,
                'location'    => $a->asset->location ? ['id' => $a->asset->location->id, 'name' => $a->asset->location->name] : null,
            ] : null,
        ]);

        return $this->success($data->toArray());
    }

    /**
     * GET /api/users/{user}/history
     * Returns history logs where the user is either the performer or the target.
     */
    public function history(Request $request, User $user): JsonResponse
    {
        $actor = $request->user();

        // RBAC check
        if (!$actor->hasPermission('user.view')) {
            if ($actor->hasPermission('user.view.team')) {
                if ($user->manager_id !== $actor->id && $user->id !== $actor->id) {
                    return $this->error('Forbidden', 403);
                }
            } else {
                if ($user->id !== $actor->id) {
                    return $this->error('Forbidden', 403);
                }
            }
        }

        $logs = \App\Models\AssetHistoryLog::where(function($q) use ($user) {
                $q->where('target_user', $user->id)
                  ->orWhere('performed_by', $user->id)
                  ->orWhere('metadata->assigned_to_id', $user->id);
            })
            ->with(['asset:id,name', 'asset.category', 'user:id,first_name,last_name,email', 'targetUser:id,first_name,last_name,email'])
            ->orderByDesc('created_at')
            ->paginate(15);

        return $this->success(
            \App\Http\Resources\AssetHistoryResource::collection($logs)->response()->getData(true),
            'User history retrieved successfully'
        );
    }

    // ─────────────────────────────────────────────────────────────────────
    // Phase 4.5C-A — Media Upload
    // POST /users/{user}/image
    // Middleware: permission:user.update  OR own profile (no extra permission needed)
    // ─────────────────────────────────────────────────────────────────────

    public function uploadImage(
        UploadImageRequest $request,
        User               $user,
        MediaService       $media
    ): JsonResponse {
        $actor = $request->user();

        // Own-profile upload is always allowed; otherwise require user.update permission
        if ($actor->id !== $user->id && !$actor->hasPermission('user.update')) {
            return $this->error('You are not authorized to update this user\'s photo.', 403);
        }

        // Resolve existing stored path (skip deletion for legacy/external URLs)
        $oldPath = $user->profile_image_url;
        if (!empty($oldPath) && (
            str_starts_with($oldPath, 'http://') || str_starts_with($oldPath, 'https://')
        )) {
            $oldPath = null;
        }

        $storedPath = $media->store($request->file('image'), 'users', $oldPath);

        $user->update(['profile_image_url' => $storedPath]);
        $user->load(['department', 'manager', 'roles']);

        return $this->success(
            new UserResource($user),
            'Profile image uploaded successfully.'
        );
    }
}
