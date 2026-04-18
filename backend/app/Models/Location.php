<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;

class Location extends Model
{
    use HasUuids, HasFactory;

    protected $fillable = ['level_id', 'name', 'description'];

    public function level()
    {
        return $this->belongsTo(Level::class);
    }
}
