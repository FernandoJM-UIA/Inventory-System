<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;

class AssetHistoryLog extends Model
{
    use HasUuids, HasFactory;

    const UPDATED_AT = null;

    protected $fillable = [
        'asset_id',
        'performed_by',
        'target_user',
        'action',
        'notes'
    ];

    public function asset() { return $this->belongsTo(Asset::class); }
    public function user() { return $this->belongsTo(User::class, 'performed_by'); }
    public function targetUser() { return $this->belongsTo(User::class, 'target_user'); }
}
