<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;

class Asset extends Model
{
    use HasUuids, SoftDeletes, HasFactory;

    protected $fillable = [
        'name',
        'serial_number',
        'uia_number',
        'image_url',
        'category_id',
        'unit_of_measure_id',
        'location_id',
        'notes',
        'status'
    ];

    public function category() { return $this->belongsTo(Category::class); }
    public function location() { return $this->belongsTo(Location::class); }
    public function unitOfMeasure() { return $this->belongsTo(UnitOfMeasure::class); }
    public function assignments() { return $this->hasMany(AssetAssignment::class); }
    public function historyLogs() { return $this->hasMany(AssetHistoryLog::class); }
}
