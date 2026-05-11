<?php

namespace App\Http\Requests\Asset;

use Illuminate\Foundation\Http\FormRequest;

class StoreAssetRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool
    {
        return true; // handled by middleware
    }

    public function rules(): array
    {
        return [
            'name' => 'required|string|max:255',
            'serial_number' => 'nullable|string|max:100',
            'uia_number' => 'required|string|max:100|unique:assets',
            'image_url' => 'nullable|url',
            'category_id' => 'required|uuid|exists:categories,id',
            'unit_of_measure_id' => 'required|uuid|exists:units_of_measure,id',
            'location_id' => 'required|uuid|exists:locations,id',
            'notes' => 'nullable|string',
            'image' => 'nullable|file|mimes:jpg,jpeg,png,webp,gif|max:5120',
        ];
    }
}
