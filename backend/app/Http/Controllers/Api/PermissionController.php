<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Permission;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;

class PermissionController extends Controller
{
    use ApiResponse;

    /**
     * List all available permissions in the system.
     */
    public function index(): JsonResponse
    {
        $permissions = Permission::orderBy('code')->get(['id', 'code', 'description']);

        return $this->success($permissions, 'Permissions retrieved successfully');
    }
}
