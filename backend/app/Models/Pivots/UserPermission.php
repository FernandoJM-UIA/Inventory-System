<?php
namespace App\Models\Pivots;

use Illuminate\Database\Eloquent\Relations\Pivot;

class UserPermission extends Pivot
{
    use \Illuminate\Database\Eloquent\Concerns\HasUuids;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'user_permissions';

    /**
     * Indicates if the IDs are auto-incrementing.
     *
     * @var bool
     */
    public $incrementing = false;

    /**
     * The attributes that should be cast.
     *
     * @var array
     */
    protected $casts = [
        'valid_from'  => 'datetime',
        'valid_until' => 'datetime',
    ];
}
