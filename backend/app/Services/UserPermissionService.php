<?php

namespace App\Services;

use App\Models\Permission;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class UserPermissionService
{
    /**
     * Return the structured permission breakdown for a user.
     */
    public function getPermissions(User $user): array
    {
        $rolePermissions = Permission::whereHas('roles', function ($q) use ($user) {
            $q->whereHas('users', fn ($u) => $u->where('users.id', $user->id));
        })->get(['id', 'code', 'description']);

        $directRows = $user->directPermissions()
            ->where(function ($q) {
                $q->whereNull('user_permissions.valid_from')
                  ->orWhere('user_permissions.valid_from', '<=', now());
            })
            ->where(function ($q) {
                $q->whereNull('user_permissions.valid_until')
                  ->orWhere('user_permissions.valid_until', '>=', now());
            })
            ->get(['permissions.id', 'permissions.code', 'permissions.description',
                   'user_permissions.effect', 'user_permissions.valid_from',
                   'user_permissions.valid_until', 'user_permissions.granted_by',
                   'user_permissions.scope', 'user_permissions.allowed_statuses']);

        // Effective = role perms + direct allow overrides − direct deny overrides
        $denied  = $directRows->where('pivot.effect', 'deny')->pluck('code')->toArray();
        $granted = $directRows->where('pivot.effect', 'allow')->pluck('code')->toArray();

        $effective = $rolePermissions
            ->pluck('code')
            ->merge($granted)
            ->unique()
            ->reject(fn ($c) => in_array($c, $denied))
            ->values();

        return [
            'role_permissions'    => $rolePermissions->map(fn ($p) => ['code' => $p->code, 'description' => $p->description]),
            'direct_permissions'  => $directRows->map(fn ($p) => [
                'code'             => $p->code,
                'description'      => $p->description,
                'effect'           => $p->pivot->effect,
                'scope'            => $p->pivot->scope,
                'allowed_statuses' => $p->pivot->allowed_statuses
                    ? json_decode($p->pivot->allowed_statuses, true)
                    : null,
                'valid_from'       => $p->pivot->valid_from,
                'valid_until'      => $p->pivot->valid_until,
                'granted_by'       => $p->pivot->granted_by,
            ]),
            'effective_permissions' => $effective,
        ];
    }

    /**
     * Grant a single direct permission (idempotent — updateOrInsert).
     */
    public function grant(
        User    $user,
        string  $permissionCode,
        User    $grantedBy,
        ?string $validFrom      = null,
        ?string $validUntil     = null,
        string  $effect         = 'allow',
        ?string $scope          = null,
        ?array  $allowedStatuses = null
    ): void {
        $permission = Permission::where('code', $permissionCode)->firstOrFail();

        DB::table('user_permissions')
            ->updateOrInsert(
                ['user_id' => $user->id, 'permission_id' => $permission->id],
                [
                    'effect'           => $effect,
                    'valid_from'       => $validFrom,
                    'valid_until'      => $validUntil,
                    'granted_by'       => $grantedBy->id,
                    'scope'            => $scope,
                    'allowed_statuses' => $allowedStatuses !== null ? json_encode($allowedStatuses) : null,
                    'updated_at'       => now(),
                    'created_at'       => now(),
                ]
            );
    }

    /**
     * Batch-grant permissions atomically.
     *
     * Each element:
     *   ['code', 'effect', 'valid_from', 'valid_until', 'scope', 'allowed_statuses']
     */
    public function grantBatch(User $user, array $permissions, User $grantedBy): void
    {
        DB::transaction(function () use ($user, $permissions, $grantedBy) {
            foreach ($permissions as $perm) {
                $this->grant(
                    $user,
                    $perm['code'],
                    $grantedBy,
                    $perm['valid_from']       ?? null,
                    $perm['valid_until']      ?? null,
                    $perm['effect']           ?? 'allow',
                    $perm['scope']            ?? null,
                    $perm['allowed_statuses'] ?? null
                );
            }
        });
    }

    /**
     * Revoke a single direct permission from a user.
     */
    public function revoke(User $user, string $permissionCode): void
    {
        $permission = Permission::where('code', $permissionCode)->firstOrFail();

        DB::table('user_permissions')
            ->where('user_id', $user->id)
            ->where('permission_id', $permission->id)
            ->delete();
    }

    /**
     * Read the scope and allowed_statuses metadata stored in the user's
     * direct permission record for a given permission code.
     *
     * Returns ['scope' => string|null, 'allowed_statuses' => array|null]
     */
    public function getDirectPermissionMeta(User $user, string $permissionCode): array
    {
        $row = DB::table('user_permissions')
            ->join('permissions', 'permissions.id', '=', 'user_permissions.permission_id')
            ->where('user_permissions.user_id', $user->id)
            ->where('permissions.code', $permissionCode)
            ->where('user_permissions.effect', 'allow')
            ->where(function ($q) {
                $q->whereNull('user_permissions.valid_from')
                  ->orWhere('user_permissions.valid_from', '<=', now());
            })
            ->where(function ($q) {
                $q->whereNull('user_permissions.valid_until')
                  ->orWhere('user_permissions.valid_until', '>=', now());
            })
            ->select('user_permissions.scope', 'user_permissions.allowed_statuses')
            ->first();

        if (!$row) {
            return ['scope' => null, 'allowed_statuses' => null];
        }

        return [
            'scope'            => $row->scope,
            'allowed_statuses' => $row->allowed_statuses
                ? json_decode($row->allowed_statuses, true)
                : null,
        ];
    }
}
