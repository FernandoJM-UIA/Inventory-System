<?php

namespace App\Services;

use Illuminate\Database\Eloquent\Model;

class LookupService
{
    /**
     * Find a record by name or create it if missing.
     * 
     * @param string $modelClass The fully qualified class name of the model.
     * @param string $name       The name to search/create.
     * @param array  $extra      Additional fields for creation (e.g., building_id for Level).
     * @return Model
     */
    public function findOrCreateByName(string $modelClass, string $name, array $extra = []): Model
    {
        $name = trim($name);
        
        // Match existing (case-insensitive where possible, but Eloquent firstWhere is fine for standard drivers)
        // For PostgreSQL, we might want to use ilike or whereRaw if we want strict case-insensitivity on non-indexed fields.
        $match = $modelClass::where('name', 'ilike', $name)->first();
        
        if ($match) {
            return $match;
        }

        // Create new
        return $modelClass::create(array_merge(['name' => $name], $extra));
    }
}
