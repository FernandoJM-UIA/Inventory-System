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
            ->withPivot('effect', 'valid_from', 'valid_until', 'granted_by', 'scope', 'allowed_statuses')
            ->withTimestamps();
    }

    public function assignments()
    {
        return $this->hasMany(AssetAssignment::class, 'user_id');
    }

    protected static array $globalPermissionCache = [];

    public function clearPermissionCache()
    {
        self::$globalPermissionCache = [];
        $this->unsetRelation('directPermissions');
        $this->unsetRelation('roles');
    }

    public function hasPermission($code)
    {
        $cacheKey = $this->id . ':' . $code;

        if (array_key_exists($cacheKey, self::$globalPermissionCache)) {
            return self::$globalPermissionCache[$cacheKey];
        }

        // 1. Check direct overrides (user_permissions)
        $override = $this->directPermissions()
            ->where('code', $code)
            ->where(function ($query) {
                $query->whereNull('user_permissions.valid_from')
                      ->orWhere('user_permissions.valid_from', '<=', now());
            })
            ->where(function ($query) {
                $query->whereNull('user_permissions.valid_until')
                      ->orWhere('user_permissions.valid_until', '>=', now());
            })
            ->first();

        if ($override) {
            return self::$globalPermissionCache[$cacheKey] = ($override->pivot->effect === 'allow');
        }

        // 2. Check Role mappings
        $hasRolePerm = $this->roles()
            ->whereHas('permissions', function ($q) use ($code) {
                $q->where('code', $code);
            })
            ->exists();

        return self::$globalPermissionCache[$cacheKey] = $hasRolePerm;
    }

    /**
     * Get the flat array of all currently active permission codes.
     * Respects roles, direct permissions, allow/deny effects, and temporal constraints.
     */
    public function getEffectivePermissions(): array
    {
        // 1. Base permissions from Roles
        $rolePermissionCodes = Permission::whereHas('roles', function ($q) {
            $q->whereHas('users', fn($u) => $u->where('users.id', $this->id));
        })->pluck('code')->toArray();

        // 2. Direct permissions (active today)
        $directRows = $this->directPermissions()
            ->where(function ($q) {
                $q->whereNull('user_permissions.valid_from')
                  ->orWhere('user_permissions.valid_from', '<=', now());
            })
            ->where(function ($q) {
                $q->whereNull('user_permissions.valid_until')
                  ->orWhere('user_permissions.valid_until', '>=', now());
            })
            ->get(['code', 'effect']);

        $denied  = $directRows->where('pivot.effect', 'deny')->pluck('code')->toArray();
        $granted = $directRows->where('pivot.effect', 'allow')->pluck('code')->toArray();

        // 3. Final merge (Role perms + Direct allows) - Direct denies
        $effective = collect($rolePermissionCodes)
            ->merge($granted)
            ->unique()
            ->reject(fn($code) => in_array($code, $denied))
            ->values();

        return $effective->toArray();
    }
}
