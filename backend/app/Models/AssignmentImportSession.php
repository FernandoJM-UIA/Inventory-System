<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Concerns\HasUuids;

class AssignmentImportSession extends Model
{
    use HasUuids;

    protected $fillable = [
        'user_id',
        'status',
        'raw_payload',
        'reconciled_data',
        'stats'
    ];

    protected $casts = [
        'raw_payload' => 'array',
        'reconciled_data' => 'array',
        'stats' => 'array',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
