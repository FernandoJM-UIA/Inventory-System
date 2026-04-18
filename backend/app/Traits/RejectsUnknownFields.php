<?php

namespace App\Traits;

use Illuminate\Http\Exceptions\HttpResponseException;

trait RejectsUnknownFields
{
    /**
     * Hook into the FormRequest lifecycle to reject any payload fields 
     * that are not explicitly defined in the rules() array.
     */
    protected function passedValidation()
    {
        // Extract top-level keys from the rules array
        $ruleKeys = collect(array_keys($this->rules()))
            ->map(fn($k) => explode('.', $k)[0])
            ->unique()
            ->toArray();

        // Extract top-level keys from the incoming payload
        $payloadKeys = array_keys($this->all());

        // Find keys in payload that are not in the rules
        $extraFields = array_diff($payloadKeys, $ruleKeys);

        if (!empty($extraFields)) {
            throw new HttpResponseException(
                response()->json([
                    'success' => false,
                    'message' => 'Unknown fields provided: ' . implode(', ', $extraFields)
                ], 422)
            );
        }
    }
}
