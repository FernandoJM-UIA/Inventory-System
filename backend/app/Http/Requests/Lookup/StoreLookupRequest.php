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
            'id' => ['sometimes', 'uuid'],
            'name' => ['required', 'string', 'max:255'],
            'isActive' => ['sometimes', 'boolean'],
        ];

        if ($this->routeIs('*units.store')) {
            $rules['abbreviation'] = ['nullable', 'string', 'max:10'];
        }

        return $rules;
    }
}
