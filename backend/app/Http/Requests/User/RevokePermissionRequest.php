<?php

namespace App\Http\Requests\User;

use Illuminate\Foundation\Http\FormRequest;

class RevokePermissionRequest extends FormRequest
{
    public function authorize(): bool { return true; }

    public function rules(): array
    {
        return [
            'permission_code' => 'required|string|exists:permissions,code',
        ];
    }
}
