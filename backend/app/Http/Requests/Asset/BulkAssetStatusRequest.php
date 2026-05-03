<?php

namespace App\Http\Requests\Asset;

use Illuminate\Foundation\Http\FormRequest;

class BulkAssetStatusRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // Authorization handled in controller
    }

    public function rules(): array
    {
        return [
            'asset_ids'      => 'required|array|min:1',
            'asset_ids.*'    => 'required|uuid',
            'status'         => 'required|string|in:assigned,available,maintenance,lost,writtenOff',
            'assigned_to_id' => 'required_if:status,assigned|exists:users,id',
            'return_deadline'=> 'nullable|date|after_or_equal:today',
            'notes'          => 'nullable|string|max:1000',
        ];
    }
}
