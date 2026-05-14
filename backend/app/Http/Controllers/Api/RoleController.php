<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Role;
use App\Models\Permission;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class RoleController extends Controller
{
    use ApiResponse;

    /**
     * List all roles with user and permission counts.
     */
    public function index(): JsonResponse
    {
        $roles = Role::withCount(['users', 'permissions'])->get();

        $data = $roles->map(function ($role) {
            return [
                'id' => $role->id,
                'name' => $role->name,
                'user_count' => $role->users_count,
                'permission_count' => $role->permissions_count,
                'is_base_role' => in_array($role->name, ['admin', 'supervisor', 'employee', 'auditor']),
            ];
        });

        return $this->success($data, 'Roles retrieved successfully');
    }

    /**
     * Show role details with its permissions.
     */
    public function show(Role $role): JsonResponse
    {
        $role->load('permissions');

        return $this->success([
            'id' => $role->id,
            'name' => $role->name,
            'is_base_role' => in_array($role->name, ['admin', 'supervisor', 'employee', 'auditor']),
            'permissions' => $role->permissions->pluck('code'),
        ], 'Role details retrieved');
    }

    /**
     * Create a new custom role.
     */
    public function store(Request $request): JsonResponse
    {
        $request->validate([
            'name' => 'required|string|unique:roles,name|max:50',
            'permissions' => 'array',
            'permissions.*' => 'string|exists:permissions,code',
        ]);

        return DB::transaction(function () use ($request) {
            $role = Role::create([
                'id' => Str::uuid()->toString(),
                'name' => strtolower($request->name),
            ]);

            if ($request->has('permissions')) {
                $permissionIds = Permission::whereIn('code', $request->permissions)->pluck('id');
                $role->permissions()->sync($permissionIds);
            }

            return $this->success($role, 'Role created successfully', 201);
        });
    }

    /**
     * Update an existing role.
     */
    public function update(Request $request, Role $role): JsonResponse
    {
        $isBaseRole = in_array($role->name, ['admin', 'supervisor', 'employee', 'auditor']);

        $rules = [
            'permissions' => 'array',
            'permissions.*' => 'string|exists:permissions,code',
        ];

        // Only allow renaming custom roles
        if (!$isBaseRole) {
            $rules['name'] = 'required|string|unique:roles,name,' . $role->id . '|max:50';
        }

        $request->validate($rules);

        return DB::transaction(function () use ($request, $role, $isBaseRole) {
            if (!$isBaseRole && $request->has('name')) {
                $role->update(['name' => strtolower($request->name)]);
            }

            if ($request->has('permissions')) {
                $permissionIds = Permission::whereIn('code', $request->permissions)->pluck('id');
                $role->permissions()->sync($permissionIds);
            }

            return $this->success($role, 'Role updated successfully');
        });
    }

    /**
     * Delete a custom role.
     */
    public function destroy(Role $role): JsonResponse
    {
        if (in_array($role->name, ['admin', 'supervisor', 'employee', 'auditor'])) {
            return $this->error('Base roles cannot be deleted', 403);
        }

        if ($role->users()->exists()) {
            return $this->error('Cannot delete role while users are assigned to it', 409);
        }

        $role->delete();

        return $this->success(null, 'Role deleted successfully');
    }
}
