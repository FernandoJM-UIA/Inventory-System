<?php

namespace App\Http\Requests\Asset;

use Illuminate\Foundation\Http\FormRequest;

class UpdateAssetRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation()
    {
        if ($this->has('status')) {
            throw new \Illuminate\Http\Exceptions\HttpResponseException(
                response()->json([
                    'success' => false,
                    'message' => 'Status must be updated via /api/assets/{id}/status endpoint.'
                ], 422)
            );
        }
    }

    public function rules(): array
    {
        return [
            'name' => 'sometimes|required|string|max:255',
            'serial_number' => 'nullable|string|max:100',
            // Ignore current asset id for unique validation
            'uia_number' => 'sometimes|required|string|max:100|unique:assets,uia_number,' . $this->route('asset')->id,
            'image_url' => 'nullable|url',
            'category_id' => 'sometimes|required|uuid|exists:categories,id',
            'unit_of_measure_id' => 'sometimes|required|uuid|exists:units_of_measure,id',
            'location_id' => 'sometimes|required|uuid|exists:locations,id',
            'notes' => 'nullable|string',
            'image' => 'nullable|file|mimes:jpg,jpeg,png,webp,gif|max:5120',
        ];
    }
}
