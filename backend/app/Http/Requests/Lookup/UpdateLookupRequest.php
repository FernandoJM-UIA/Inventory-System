<?php

namespace App\Http\Requests\Lookup;

use Illuminate\Foundation\Http\FormRequest;

class UpdateLookupRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $rules = [
            'name' => ['sometimes', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
        ];

        if ($this->routeIs('*locations.update')) {
            $rules['level_id'] = ['sometimes', 'uuid', 'exists:levels,id'];
        }

        if ($this->routeIs('*levels.update')) {
            $rules['building_id'] = ['sometimes', 'uuid', 'exists:buildings,id'];
            $rules['level_number'] = ['sometimes', 'integer'];
        }

        if ($this->routeIs('*buildings.update')) {
            $rules['department_id'] = ['sometimes', 'uuid', 'exists:departments,id'];
        }
        
        if ($this->routeIs('*categories.update')) {
            $rules['description'] = ['sometimes', 'string'];
        }
        
        if ($this->routeIs('*units.update')) {
            $rules['abbreviation'] = ['sometimes', 'string', 'max:50'];
        }

        return $rules;
    }
}
