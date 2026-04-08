<?php

namespace App\Http\Requests\User;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Accepts an array of permissions in a single batch request.
 *
 * Body:
 * {
 *   "permissions": [
 *     {"code": "asset.assign", "effect": "allow"},
 *     {"code": "asset.return", "effect": "deny", "valid_until": "2026-12-31"}
 *   ]
 * }
 *
 * For backward compatibility, also still accepts the old single-item shape:
 * { "permission_code": "asset.create", "effect": "allow" }
 */
class GrantPermissionRequest extends FormRequest
{
    public function authorize(): bool { return true; }

    public function rules(): array
    {
        return [
            // ── Batch input (new) ─────────────────────────────────────────
            'permissions'              => 'sometimes|array|min:1',
            'permissions.*.code'       => 'required_with:permissions|string|exists:permissions,code',
            'permissions.*.effect'     => 'sometimes|in:allow,deny',
            'permissions.*.valid_from' => 'nullable|date',
            'permissions.*.valid_until'=> 'nullable|date|after:permissions.*.valid_from',

            // ── Single input (legacy) ─────────────────────────────────────
            'permission_code' => 'required_without:permissions|string|exists:permissions,code',
            'effect'          => 'sometimes|in:allow,deny',
            'valid_from'      => 'nullable|date',
            'valid_until'     => 'nullable|date|after:valid_from',
        ];
    }

    /**
     * Normalize input into a unified array of permission descriptors,
     * regardless of whether the batch or legacy shape was used.
     */
    public function normalizedPermissions(): array
    {
        if ($this->has('permissions')) {
            return array_map(fn ($p) => [
                'code'        => $p['code'],
                'effect'      => $p['effect']      ?? 'allow',
                'valid_from'  => $p['valid_from']  ?? null,
                'valid_until' => $p['valid_until'] ?? null,
            ], $this->permissions);
        }

        // Legacy single-item shape
        return [[
            'code'        => $this->permission_code,
            'effect'      => $this->effect      ?? 'allow',
            'valid_from'  => $this->valid_from  ?? null,
            'valid_until' => $this->valid_until ?? null,
        ]];
    }
}
