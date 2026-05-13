<?php

namespace App\Services;

use App\Models\User;
use App\Models\Role;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\DB;
use App\Services\MediaService;
use Illuminate\Http\UploadedFile;

class UserService
{
    protected $mediaService;

    public function __construct(MediaService $mediaService)
    {
        $this->mediaService = $mediaService;
    }

    /**
     * Create a new user with standard business rules.
     */
    public function createUser(array $data, User $actor, ?UploadedFile $image = null): User
    {
        return DB::transaction(function () use ($data, $actor, $image) {
            // ── 1. Security Scope Guard ──────────────────────────────────────
            if ($actor->hasPermission('user.create') && !$actor->hasPermission('user.update')) {
                // Actor is a Supervisor
                $requestedRole = strtolower($data['role'] ?? '');
                if (in_array($requestedRole, ['admin', 'supervisor'])) {
                    throw new \Illuminate\Auth\Access\AuthorizationException('Supervisors cannot create admin or supervisor accounts.');
                }
                $data['manager_id'] = $actor->id;
            }

            // ── 2. Password Hashing ──────────────────────────────────────────
            if (!empty($data['password'])) {
                $data['password'] = Hash::make($data['password']);
            }

            // ── 3. Initial Creation ──────────────────────────────────────────
            $user = User::create($data);

            // ── 4. Role Assignment ───────────────────────────────────────────
            $roleName = strtolower($data['role'] ?? 'employee');
            $role = Role::where('name', $roleName)->first();
            if ($role) {
                $user->roles()->attach($role->id);
            }

            // ── 5. Image Handling ────────────────────────────────────────────
            if ($image) {
                $storedPath = $this->mediaService->store($image, 'users');
                $user->update(['profile_image_url' => $storedPath]);
            }

            return $user->load(['department', 'manager', 'roles']);
        });
    }

    /**
     * Update an existing user with standard business rules.
     */
    public function updateUser(User $user, array $data, User $actor, ?UploadedFile $image = null): User
    {
        return DB::transaction(function () use ($user, $data, $actor, $image) {
            // ── 1. Security Scope Guard ──────────────────────────────────────
            if (!$actor->hasPermission('user.update')) {
                if ($actor->hasPermission('user.update.team')) {
                    if ($user->manager_id !== $actor->id) {
                        throw new \Illuminate\Auth\Access\AuthorizationException('You can only update users within your team.');
                    }
                } else {
                    throw new \Illuminate\Auth\Access\AuthorizationException('Forbidden');
                }
            }

            // ── 2. Password Hashing ──────────────────────────────────────────
            if (!empty($data['password'])) {
                $data['password'] = Hash::make($data['password']);
            } else {
                unset($data['password']);
            }

            // ── 3. Metadata Update ───────────────────────────────────────────
            // Prevent clearing profile_image_url if not explicitly intended
            if ($image || (isset($data['profile_image_url']) && empty($data['profile_image_url']))) {
                unset($data['profile_image_url']);
            }

            $user->update($data);

            // ── 4. Role Assignment ───────────────────────────────────────────
            if (!empty($data['role'])) {
                $roleName = strtolower($data['role']);
                $role = Role::where('name', $roleName)->first();
                if ($role) {
                    $user->roles()->sync([$role->id]);
                }
            }

            // ── 5. Image Handling ────────────────────────────────────────────
            if ($image) {
                $oldPath = $user->profile_image_url;
                // Don't delete if it's a legacy external URL
                if (!empty($oldPath) && (str_starts_with($oldPath, 'http://') || str_starts_with($oldPath, 'https://'))) {
                    $oldPath = null;
                }
                
                $storedPath = $this->mediaService->store($image, 'users', $oldPath);
                $user->update(['profile_image_url' => $storedPath]);
            }

            return $user->load(['department', 'manager', 'roles']);
        });
    }
}
