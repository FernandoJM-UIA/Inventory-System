<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;

class Level extends Model
{
    use HasUuids, HasFactory;

    protected $fillable = ['building_id', 'name', 'level_number'];

    public function building()
    {
        return $this->belongsTo(Building::class);
    }
}
