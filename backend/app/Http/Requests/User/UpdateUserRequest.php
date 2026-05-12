<?php

namespace App\Http\Requests\User;

use Illuminate\Foundation\Http\FormRequest;

class UpdateUserRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation()
    {
        if ($this->has('is_active')) {
            $val = $this->is_active;
            if ($val === 'true') {
                $this->merge(['is_active' => true]);
            } elseif ($val === 'false') {
                $this->merge(['is_active' => false]);
            }
        }
    }

    public function rules(): array
    {
        $userId = $this->route('user')->id;
        
        return [
            'first_name' => 'sometimes|required|string|max:100',
            'last_name' => 'sometimes|required|string|max:100',
            'email' => 'sometimes|required|email|max:255|unique:users,email,' . $userId,
            'password' => 'nullable|string|min:8',
            'employee_number' => 'nullable|string|max:50|unique:users,employee_number,' . $userId,
            'profile_image_url' => 'nullable|url',
            'department_id' => 'sometimes|required|uuid|exists:departments,id',
            'building_id' => 'nullable|uuid|exists:buildings,id',
            'level_id' => 'nullable|uuid|exists:levels,id',
            'manager_id' => 'nullable|uuid|exists:users,id',
            'is_active' => 'boolean',
            'role' => 'nullable|string',
            'image' => 'nullable|file|mimes:jpg,jpeg,png,webp,gif|max:5120',
        ];
    }
}
