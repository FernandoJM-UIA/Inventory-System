<?php

namespace App\Services;

use App\Models\Permission;
use App\Models\User;
use App\Support\PermissionInterval;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class UserPermissionService
{
    // ─── Legacy permissions never exposed in effective_permissions ────────────
    private const LEGACY_PERMISSIONS = ['asset.assign', 'asset.return'];

    // =========================================================================
    // READ
    // =========================================================================

    /**
     * Return the structured permission breakdown for a user.
     *
     * • role_permissions      — codes granted via assigned roles
     * • direct_permissions    — all intervals (active / scheduled / expired)
     * • effective_permissions — ACTIVE-ONLY, deduplicated, deny wins
     *
     * Frontend contract: effective_permissions is a plain array of strings.
     */
    public function getPermissions(User $user): array
    {
        // 1. Role permissions — single EXISTS query, efficient.
        $rolePermissions = Permission::whereHas('roles', function ($q) use ($user) {
            $q->whereHas('users', fn ($u) => $u->where('users.id', $user->id));
        })->get(['id', 'code', 'description']);

        // 2. All direct intervals (active + scheduled + expired) for display.
        $directRows = $user->directPermissions()
            ->orderBy('permissions.code')
            ->orderByRaw('user_permissions.valid_from ASC NULLS FIRST')
            ->get();

        $now = CarbonImmutable::now();

        $mappedDirect = $directRows->map(function ($p) {
            $interval = new PermissionInterval($p->pivot->valid_from, $p->pivot->valid_until);

            return [
                'id'               => $p->pivot->id,
                'code'             => $p->code,
                'description'      => $p->description,
                'effect'           => $p->pivot->effect,
                'scope'            => $p->pivot->scope,
                'status'           => $interval->status(),
                'allowed_statuses' => $p->pivot->allowed_statuses
                    ? json_decode($p->pivot->allowed_statuses, true)
                    : null,
                'valid_from'       => $p->pivot->valid_from?->toIso8601String(),
                'valid_until'      => $p->pivot->valid_until?->toIso8601String(),
                'granted_by'       => $p->pivot->granted_by,
            ];
        });

        // 3. Effective — active rows ONLY, deny wins.
        $activeOnly     = $mappedDirect->where('status', 'active');
        $activeDenySet  = $activeOnly->where('effect', 'deny')->pluck('code')->unique()->toArray();
        $activeAllowSet = $activeOnly->where('effect', 'allow')->pluck('code')->unique()->toArray();

        $effective = collect($rolePermissions->pluck('code'))
            ->merge($activeAllowSet)
            ->unique()
            ->reject(fn ($c) => in_array($c, $activeDenySet) || in_array($c, self::LEGACY_PERMISSIONS))
            ->values()
            ->toArray();

        return [
            'role_permissions'      => $rolePermissions->map(fn ($p) => [
                'code'        => $p->code,
                'description' => $p->description,
            ]),
            'direct_permissions'    => $mappedDirect->values(),
            'effective_permissions' => $effective,
        ];
    }

    /**
     * Read the scope/allowed_statuses metadata for the ACTIVE ALLOW record
     * of a given permission code.
     */
    public function getDirectPermissionMeta(User $user, string $permissionCode): array
    {
        $now = now();

        $row = DB::table('user_permissions')
            ->join('permissions', 'permissions.id', '=', 'user_permissions.permission_id')
            ->where('user_permissions.user_id', $user->id)
            ->where('permissions.code', $permissionCode)
            ->where('user_permissions.effect', 'allow')
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_from')
                  ->orWhere('user_permissions.valid_from', '<=', $now);
            })
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_until')
                  ->orWhere('user_permissions.valid_until', '>=', $now);
            })
            ->select('user_permissions.scope', 'user_permissions.allowed_statuses')
            ->first();

        if (! $row) {
            return ['scope' => null, 'allowed_statuses' => null];
        }

        return [
            'scope'            => $row->scope,
            'allowed_statuses' => $row->allowed_statuses
                ? json_decode($row->allowed_statuses, true)
                : null,
        ];
    }

    // =========================================================================
    // WRITE
    // =========================================================================

    /**
     * Grant a direct permission interval.
     *
     * Idempotency rules:
     *   1. If an EXACT duplicate (same user, permission, effect, valid_from,
     *      valid_until) already exists → skip silently.
     *   2. Past valid_from → normalised to NULL (immediate activation).
     *
     * Overlap handling:
     *   • Multiple non-identical intervals for the same code ARE allowed
     *     (scheduling future changes).
     *   • The authorization engine resolves precedence at query time.
     *   • This prevents the "blind accumulation" bug.
     *
     * Transactions: caller (grantBatch) wraps in a DB::transaction when
     * multiple grants are processed atomically.
     */
    public function grant(
        User    $user,
        string  $permissionCode,
        User    $grantedBy,
        ?string $validFrom       = null,
        ?string $validUntil      = null,
        string  $effect          = 'allow',
        ?string $scope           = null,
        ?array  $allowedStatuses = null
    ): void {
        $permission = Permission::where('code', $permissionCode)->firstOrFail();

        // ── Normalise and parse dates ────────────────────────────────────────
        // Store valid_from / valid_until EXACTLY as provided.
        // The SQL temporal filter (valid_from <= now) already handles activation
        // correctly — a past valid_from simply means "started in the past" = active.
        // We do NOT null out past valid_from values; that would destroy the audit trail.
        $interval = new PermissionInterval($validFrom, $validUntil);
        $from     = $interval->validFrom;
        $until    = $interval->validUntil;

        // ── Idempotency check ────────────────────────────────────────────────
        // Compare the NORMALISED values (what would be written) to avoid
        // re-inserting after a past-date normalisation cycle.
        $exists = DB::table('user_permissions')
            ->where('user_id', $user->id)
            ->where('permission_id', $permission->id)
            ->where('effect', $effect)
            ->where(function ($q) use ($from) {
                if ($from === null) {
                    $q->whereNull('valid_from');
                } else {
                    $q->where('valid_from', $from->toDateTimeString());
                }
            })
            ->where(function ($q) use ($until) {
                if ($until === null) {
                    $q->whereNull('valid_until');
                } else {
                    $q->where('valid_until', $until->toDateTimeString());
                }
            })
            ->exists();

        if ($exists) {
            return; // Idempotent — no duplicate written.
        }

        // ── Close conflicting open-ended intervals ───────────────────────────
        // When a new interval is created for a permission, any open-ended row
        // (valid_until IS NULL) with the OPPOSITE effect is automatically closed.
        //
        // Example: deny(valid_from=01:05, valid_until=NULL) + allow(valid_from=02:25)
        //   → deny is closed: valid_until set to 02:25
        //   → timeline: [deny 01:05→02:25] [allow 02:25→∞]
        //
        // This prevents the "stale open-ended deny suppresses new allow" bug.
        // Rows that already have a valid_until are untouched (they are already bounded).
        $oppositeEffect  = ($effect === 'allow') ? 'deny' : 'allow';
        $closingTimestamp = $from ?? now(); // Close at the new interval's start, or now

        DB::table('user_permissions')
            ->where('user_id', $user->id)
            ->where('permission_id', $permission->id)
            ->where('effect', $oppositeEffect)
            ->whereNull('valid_until') // Only close open-ended intervals
            ->where(function ($q) use ($closingTimestamp) {
                // Only close rows whose valid_from is BEFORE the new interval starts.
                // This leaves future opposite-effect intervals untouched.
                $q->whereNull('valid_from')
                  ->orWhere('valid_from', '<=', $closingTimestamp);
            })
            ->update([
                'valid_until' => $closingTimestamp,
                'updated_at'  => now(),
            ]);

        DB::table('user_permissions')->insert([
            'id'               => Str::uuid()->toString(),
            'user_id'          => $user->id,
            'permission_id'    => $permission->id,
            'effect'           => $effect,
            'valid_from'       => $from,
            'valid_until'      => $until,
            'granted_by'       => $grantedBy->id,
            'scope'            => $scope,
            'allowed_statuses' => $allowedStatuses !== null ? json_encode($allowedStatuses) : null,
            'created_at'       => now(),
            'updated_at'       => now(),
        ]);
    }

    /**
     * Batch-grant permissions atomically.
     *
     * Each element: ['code', 'effect', 'valid_from', 'valid_until',
     *                'scope', 'allowed_statuses']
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
     * Revoke a direct permission.
     *
     * Targeted revocation (preferred):
     *   Pass $intervalId (the pivot UUID) to delete ONE specific interval.
     *
     * Broad revocation (backward-compatible):
     *   Omit $intervalId to delete ALL intervals for the given permission code.
     */
    public function revoke(User $user, string $permissionCode, ?string $intervalId = null): void
    {
        $query = DB::table('user_permissions')->where('user_id', $user->id);

        if ($intervalId !== null) {
            // Targeted: delete exactly one interval by its primary key.
            $query->where('id', $intervalId);
        } else {
            // Broad: delete all intervals for this permission code.
            $permission = Permission::where('code', $permissionCode)->firstOrFail();
            $query->where('permission_id', $permission->id);
        }

        $query->delete();
    }
}
