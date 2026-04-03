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

    public function index(Request $request): JsonResponse
    {
        $query = User::with(['department', 'building', 'level', 'manager']);
        
        if ($request->user()->hasPermission('user.view.team') && !$request->user()->hasPermission('user.view')) {
            $query->where('manager_id', $request->user()->id)
                  ->orWhere('id', $request->user()->id);
        }

        $users = $query->paginate(15);
        return $this->success(UserResource::collection($users)->response()->getData(true));
    }

    public function show(Request $request, User $user): JsonResponse
    {
        if ($request->user()->hasPermission('user.view.team') && !$request->user()->hasPermission('user.view')) {
            if ($user->manager_id !== $request->user()->id && $user->id !== $request->user()->id) {
                return $this->error('Forbidden', 403);
            }
        }

        $user->load(['department', 'building', 'level', 'manager', 'roles', 'directPermissions']);
        return $this->success(new UserResource($user));
    }

    public function store(StoreUserRequest $request): JsonResponse
    {
        return DB::transaction(function () use ($request) {
            $data = $request->validated();
            $data['password'] = Hash::make($data['password']);
            
            $user = User::create($data);
            $user->load(['department', 'building', 'level']);
            
            return $this->success(new UserResource($user), 'User created successfully', 201);
        });
    }

    public function update(UpdateUserRequest $request, User $user): JsonResponse
    {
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
}
