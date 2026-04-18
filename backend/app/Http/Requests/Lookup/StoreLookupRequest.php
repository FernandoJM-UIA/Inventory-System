<?php

namespace App\Http\Requests\Lookup;

use Illuminate\Foundation\Http\FormRequest;

class StoreLookupRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $rules = [
            'name' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
        ];

        if ($this->routeIs('*locations.store')) {
            $rules['level_id'] = ['required', 'uuid', 'exists:levels,id'];
        }

        if ($this->routeIs('*levels.store')) {
            $rules['building_id'] = ['required', 'uuid', 'exists:buildings,id'];
            $rules['level_number'] = ['required', 'integer'];
            $rules['name'] = ['nullable', 'string', 'max:255'];
        }

        if ($this->routeIs('*buildings.store')) {
            $rules['department_id'] = ['required', 'uuid', 'exists:departments,id'];
        }
        
        if ($this->routeIs('*categories.store')) {
            $rules['description'] = ['required', 'string'];
        }
        
        if ($this->routeIs('*units.store')) {
            $rules['abbreviation'] = ['required', 'string', 'max:50'];
        }

        return $rules;
    }
}
