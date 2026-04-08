<?php

namespace App\Http\Requests\Asset;

use Illuminate\Foundation\Http\FormRequest;

class ChangeAssetStatusRequest extends FormRequest
{
    public function authorize(): bool { return true; }

    public function rules(): array
    {
        return [
            'status' => [
                'required',
                'string',
                \Illuminate\Validation\Rule::in([
                    'available', 'assigned', 'maintenance', 'lost', 'writtenOff',
                ]),
            ],
            'notes' => 'nullable|string|max:1000',
        ];
    }
}
