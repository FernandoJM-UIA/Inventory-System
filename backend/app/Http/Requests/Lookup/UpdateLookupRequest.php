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
            'id' => ['sometimes', 'uuid'],
            'name' => ['sometimes', 'string', 'max:255'],
            'isActive' => ['sometimes', 'boolean'],
        ];

        if ($this->routeIs('*units.update')) {
            $rules['abbreviation'] = ['nullable', 'string', 'max:10'];
        }

        return $rules;
    }
}
