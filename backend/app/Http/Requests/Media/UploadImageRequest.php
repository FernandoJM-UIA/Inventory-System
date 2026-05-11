<?php

namespace App\Http\Requests\Media;

use Illuminate\Foundation\Http\FormRequest;

class UploadImageRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // Authorization is handled by route-level permission middleware
    }

    public function rules(): array
    {
        return [
            'image' => [
                'required',
                'file',
                'mimes:jpg,jpeg,png,webp,gif',
                'max:5120', // 5 MB in kilobytes
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'image.required' => 'An image file is required.',
            'image.mimes'    => 'The image must be a JPEG, PNG, WebP, or GIF file.',
            'image.max'      => 'The image may not be larger than 5 MB.',
        ];
    }
}
