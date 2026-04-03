<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Concerns\HasUuids;

class UnitOfMeasure extends Model
{
    use HasUuids;

    protected $table = 'units_of_measure';
    protected $fillable = ['name', 'abbreviation'];
}
