<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\SoftDeletes;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    /** @use HasFactory<\Database\Factories\UserFactory> */
    use HasApiTokens, HasFactory, Notifiable, HasUuids, SoftDeletes;

    /**
     * The attributes that are not mass assignable.
     *
     * @var array<string>
     */
    protected $fillable = [
        'first_name',
        'last_name',
        'email',
        'employee_number',
        'profile_image_url',
        'password',
        'must_change_password',
        'department_id',
        'building_id',
        'level_id',
        'manager_id',
        'is_active'
    ];

    /**
     * The attributes that should be hidden for serialization.
     *
     * @var list<string>
     */
    protected $hidden = [
        'password',
        'remember_token',
    ];

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }

    public function roles()
    {
        return $this->belongsToMany(Role::class, 'user_roles');
    }

    public function department() { return $this->belongsTo(Department::class); }
    public function building() { return $this->belongsTo(Building::class); }
    public function level() { return $this->belongsTo(Level::class); }
    public function manager() { return $this->belongsTo(User::class, 'manager_id'); }

    public function directPermissions()
    {
        return $this->belongsToMany(Permission::class, 'user_permissions')
            ->using(\App\Models\Pivots\UserPermission::class)
            ->withPivot(['id', 'effect', 'valid_from', 'valid_until', 'granted_by', 'scope', 'allowed_statuses'])
            ->withTimestamps();
    }

    public function assignments()
    {
        return $this->hasMany(AssetAssignment::class, 'user_id');
    }

    /**
     * Per-instance permission cache.
     * Scope: single request/model-instance lifetime.
     * Not shared between instances — fresh() gets a clean cache automatically.
     */
    private array $permissionCache = [];

    /**
     * Reset the cache for this instance (e.g., after granting/revoking).
     */
    public function clearPermissionCache(): void
    {
        $this->permissionCache = [];
        $this->unsetRelation('directPermissions');
        $this->unsetRelation('roles');
    }

    /**
     * No-op static flush kept for backward compatibility with test helpers
     * and any code that still calls User::flushPermissionCache().
     */
    public static function flushPermissionCache(): void
    {
        // Instance-level cache — nothing to flush globally.
        // Kept for API stability.
    }

    public function hasPermission($code)
    {
        $cacheKey = $this->id . ':' . $code;

        if (array_key_exists($cacheKey, $this->permissionCache)) {
            return $this->permissionCache[$cacheKey];
        }

        $now = now();

        // ── Build the reusable active-window subquery ─────────────────────
        // (valid_from IS NULL OR valid_from <= now)
        // AND (valid_until IS NULL OR valid_until >= now)
        $activeWindow = function ($q) use ($now) {
            $q->where(function ($q2) use ($now) {
                $q2->whereNull('user_permissions.valid_from')
                   ->orWhere('user_permissions.valid_from', '<=', $now);
            })->where(function ($q2) use ($now) {
                $q2->whereNull('user_permissions.valid_until')
                   ->orWhere('user_permissions.valid_until', '>=', $now);
            });
        };

        // 1. Fast EXISTS check for an active DENY — deny wins immediately.
        $activeDenyExists = \Illuminate\Support\Facades\DB::table('user_permissions')
            ->join('permissions', 'permissions.id', '=', 'user_permissions.permission_id')
            ->where('user_permissions.user_id', $this->id)
            ->where('permissions.code', $code)
            ->where('user_permissions.effect', 'deny')
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_from')
                  ->orWhere('user_permissions.valid_from', '<=', $now);
            })
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_until')
                  ->orWhere('user_permissions.valid_until', '>=', $now);
            })
            ->exists();

        if ($activeDenyExists) {
            return $this->permissionCache[$cacheKey] = false;
        }

        // 2. EXISTS check for an active ALLOW override.
        $activeAllowExists = \Illuminate\Support\Facades\DB::table('user_permissions')
            ->join('permissions', 'permissions.id', '=', 'user_permissions.permission_id')
            ->where('user_permissions.user_id', $this->id)
            ->where('permissions.code', $code)
            ->where('user_permissions.effect', 'allow')
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_from')
                  ->orWhere('user_permissions.valid_from', '<=', $now);
            })
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_until')
                  ->orWhere('user_permissions.valid_until', '>=', $now);
            })
            ->exists();

        if ($activeAllowExists) {
            return $this->permissionCache[$cacheKey] = true;
        }

        // 3. Fall back to role permissions.
        $hasRolePerm = $this->roles()
            ->whereHas('permissions', fn ($q) => $q->where('code', $code))
            ->exists();

        return $this->permissionCache[$cacheKey] = $hasRolePerm;
    }

    /**
     * Return the flat array of all currently ACTIVE permission codes.
     *
     * Algorithm (deterministic):
     *   1. Collect role permission codes via a single EXISTS-based query.
     *   2. Query ONLY active direct rows from DB (temporal filter in SQL).
     *   3. Build activeDenySet and activeAllowSet.
     *   4. Merge role codes + activeAllowSet → unique → remove activeDenySet.
     *
     * Frontend contract: returns ["code1", "code2", ...] — active only.
     */
    public function getEffectivePermissions(): array
    {
        $now = now();

        // 1. Role permissions — single query.
        $rolePermissionCodes = Permission::whereHas('roles', function ($q) {
            $q->whereHas('users', fn ($u) => $u->where('users.id', $this->id));
        })->pluck('code')->toArray();

        // 2. Active direct rows only — temporal filter applied in SQL.
        $activeDirectRows = \Illuminate\Support\Facades\DB::table('user_permissions')
            ->join('permissions', 'permissions.id', '=', 'user_permissions.permission_id')
            ->where('user_permissions.user_id', $this->id)
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_from')
                  ->orWhere('user_permissions.valid_from', '<=', $now);
            })
            ->where(function ($q) use ($now) {
                $q->whereNull('user_permissions.valid_until')
                  ->orWhere('user_permissions.valid_until', '>=', $now);
            })
            ->select('permissions.code', 'user_permissions.effect')
            ->get();

        // 3. Build deduplicated deny/allow sets.
        $activeDenySet  = $activeDirectRows->where('effect', 'deny')->pluck('code')->unique()->toArray();
        $activeAllowSet = $activeDirectRows->where('effect', 'allow')->pluck('code')->unique()->toArray();

        // 4. Merge and apply precedence.
        return collect($rolePermissionCodes)
            ->merge($activeAllowSet)
            ->unique()
            ->reject(fn ($code) => in_array($code, $activeDenySet))
            ->values()
            ->toArray();
    }
}
