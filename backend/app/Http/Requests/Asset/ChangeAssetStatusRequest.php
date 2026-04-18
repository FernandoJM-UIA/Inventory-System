<?php

namespace App\Http\Requests\Asset;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Context-aware status change request.
 *
 * When status = "assigned":
 *   - assigned_to  → required (must exist in users table)
 *   - return_deadline → nullable|date
 *   - notes → nullable
 *
 * When status != "assigned":
 *   - assigned_to must NOT be present (strict mode – 422 if sent)
 */
class ChangeAssetStatusRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool { return true; }

    public function rules(): array
    {
        return [
            'status' => [
                'required',
                'string',
                Rule::in(['available', 'assigned', 'maintenance', 'lost', 'writtenOff']),
            ],

            // Only required when transitioning to 'assigned'
            'assigned_to'     => [
                Rule::requiredIf(fn () => $this->input('status') === 'assigned'),
                'nullable',
                'uuid',
                'exists:users,id',
            ],

            'return_deadline' => 'nullable|date',
            'notes'           => 'nullable|string|max:1000',
        ];
    }

    public function messages(): array
    {
        return [
            'assigned_to.required' => 'The assigned_to field is required when assigning an asset.',
            'assigned_to.exists'   => 'The specified user does not exist.',
            'assigned_to.uuid'     => 'The assigned_to field must be a valid UUID.',
        ];
    }

    /**
     * After base validation passes, apply contextual cross-field rules:
     * - Reject assigned_to when status is NOT "assigned" (strict mode).
     */
    public function withValidator(\Illuminate\Contracts\Validation\Validator $validator): void
    {
        $validator->after(function ($v) {
            if ($this->input('status') !== 'assigned' && $this->has('assigned_to') && $this->input('assigned_to') !== null) {
                $v->errors()->add(
                    'assigned_to',
                    'assigned_to must not be provided when status is not "assigned".'
                );
            }
        });
    }
}
