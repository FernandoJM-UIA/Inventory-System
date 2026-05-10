<?php

namespace App\Http\Requests\User;

use Illuminate\Foundation\Http\FormRequest;

class RevokePermissionRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool { return true; }

    public function rules(): array
    {
        return [
            'permission_code' => 'required|string|exists:permissions,code',
            // Optional: target a specific interval by its pivot UUID.
            // When omitted, all intervals for the permission_code are removed.
            'permission_id'   => 'sometimes|nullable|uuid',
        ];
    }
}
