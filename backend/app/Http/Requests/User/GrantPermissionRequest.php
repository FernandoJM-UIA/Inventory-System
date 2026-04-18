<?php

namespace App\Http\Requests\User;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Accepts batch or single permission grant with optional scope + allowed_statuses.
 *
 * Batch shape:
 * {
 *   "permissions": [
 *     {"code": "asset.change_status", "effect": "allow", "scope": "team",
 *      "allowed_statuses": ["assigned","available"]}
 *   ]
 * }
 *
 * Legacy single shape (backward compat):
 * { "permission_code": "asset.change_status", "effect": "allow", "scope": "own" }
 */
class GrantPermissionRequest extends FormRequest
{
    use \App\Traits\RejectsUnknownFields;

    public function authorize(): bool { return true; }

    public function rules(): array
    {
        return [
            // ── Batch input ───────────────────────────────────────────────
            'permissions'                        => 'sometimes|array|min:1',
            'permissions.*.code'                 => 'required_with:permissions|string|exists:permissions,code',
            'permissions.*.effect'               => 'sometimes|in:allow,deny',
            'permissions.*.scope'                => 'nullable|in:own,team,all',
            'permissions.*.allowed_statuses'     => 'nullable|array',
            'permissions.*.allowed_statuses.*'   => 'string|in:available,assigned,maintenance,lost,writtenOff',
            'permissions.*.valid_from'           => 'nullable|date',
            'permissions.*.valid_until'          => 'nullable|date|after:permissions.*.valid_from',

            // ── Legacy single shape ───────────────────────────────────────
            'permission_code'    => 'required_without:permissions|string|exists:permissions,code',
            'effect'             => 'sometimes|in:allow,deny',
            'scope'              => 'nullable|in:own,team,all',
            'allowed_statuses'   => 'nullable|array',
            'allowed_statuses.*' => 'string|in:available,assigned,maintenance,lost,writtenOff',
            'valid_from'         => 'nullable|date',
            'valid_until'        => 'nullable|date|after:valid_from',
        ];
    }

    /**
     * Normalize into a unified array regardless of input shape.
     */
    public function normalizedPermissions(): array
    {
        if ($this->has('permissions')) {
            return array_map(fn ($p) => [
                'code'             => $p['code'],
                'effect'           => $p['effect']           ?? 'allow',
                'scope'            => $p['scope']            ?? null,
                'allowed_statuses' => $p['allowed_statuses'] ?? null,
                'valid_from'       => $p['valid_from']       ?? null,
                'valid_until'      => $p['valid_until']      ?? null,
            ], $this->permissions);
        }

        return [[
            'code'             => $this->permission_code,
            'effect'           => $this->effect           ?? 'allow',
            'scope'            => $this->scope            ?? null,
            'allowed_statuses' => $this->allowed_statuses ?? null,
            'valid_from'       => $this->valid_from       ?? null,
            'valid_until'      => $this->valid_until      ?? null,
        ]];
    }
}
