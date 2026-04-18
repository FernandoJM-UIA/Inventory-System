<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\User;
use Illuminate\Support\Facades\Hash;

use App\Traits\ApiResponse;

class AuthController extends Controller
{
    use ApiResponse;
    public function login(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
            'password' => 'required'
        ]);

        $user = User::where('email', $request->email)->first();

        if (!$user || !Hash::check($request->password, $user->password)) {
            return $this->error('Invalid credentials', 401);
        }

        if (isset($user->is_active) && !$user->is_active) {
            return $this->error('User inactive', 403);
        }

        $token = $user->createToken('api-token')->plainTextToken;
        $user->load(['department', 'manager', 'roles']);

        return $this->success([
            'token' => $token,
            'user' => new \App\Http\Resources\UserResource($user)
        ], 'Login successful');
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();
        return $this->success(null, 'Logged out successfully');
    }

    public function me(Request $request)
    {
        $user = $request->user();
        $user->load(['department', 'manager', 'roles', 'directPermissions']);
        return $this->success(new \App\Http\Resources\UserResource($user));
    }
}
