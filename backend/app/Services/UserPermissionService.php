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
                   'user_permissions.valid_until', 'user_permissions.granted_by']);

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
                'code'        => $p->code,
                'description' => $p->description,
                'effect'      => $p->pivot->effect,
                'valid_from'  => $p->pivot->valid_from,
                'valid_until' => $p->pivot->valid_until,
                'granted_by'  => $p->pivot->granted_by,
            ]),
            'effective_permissions' => $effective,
        ];
    }

    /**
     * Grant a direct permission to a user.
     * Idempotent — if already granted, updates the record.
     */
    public function grant(User $user, string $permissionCode, User $grantedBy, ?string $validFrom = null, ?string $validUntil = null, string $effect = 'allow'): void
    {
        $permission = Permission::where('code', $permissionCode)->firstOrFail();

        DB::table('user_permissions')
            ->updateOrInsert(
                ['user_id' => $user->id, 'permission_id' => $permission->id],
                [
                    'effect'       => $effect,
                    'valid_from'   => $validFrom,
                    'valid_until'  => $validUntil,
                    'granted_by'   => $grantedBy->id,
                    'updated_at'   => now(),
                    'created_at'   => now(),
                ]
            );
    }

    /**
     * Revoke a direct permission from a user.
     */
    public function revoke(User $user, string $permissionCode): void
    {
        $permission = Permission::where('code', $permissionCode)->firstOrFail();

        DB::table('user_permissions')
            ->where('user_id', $user->id)
            ->where('permission_id', $permission->id)
            ->delete();
    }
}
