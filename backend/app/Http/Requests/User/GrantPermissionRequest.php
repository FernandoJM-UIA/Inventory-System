<?php

namespace App\Http\Requests\User;

use Illuminate\Foundation\Http\FormRequest;

class GrantPermissionRequest extends FormRequest
{
    public function authorize(): bool { return true; }

    public function rules(): array
    {
        return [
            'permission_code' => 'required|string|exists:permissions,code',
            'effect'          => 'sometimes|in:allow,deny',
            'valid_from'      => 'nullable|date',
            'valid_until'     => 'nullable|date|after:valid_from',
        ];
    }
}
