<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use App\Services\MediaService;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'first_name' => $this->first_name,
            'last_name' => $this->last_name,
            'full_name' => "{$this->first_name} {$this->last_name}",
            'email' => $this->email,
            'employee_number' => $this->employee_number,
            'is_active' => $this->is_active,
            'manager_id' => $this->manager_id,
            'department_id' => $this->department_id,
            'profile_image_url' => MediaService::resolveUrl($this->profile_image_url),
            'building_id' => $this->building_id,
            'level_id' => $this->level_id,
            'created_at' => $this->created_at?->toIso8601String(),
            'department' => $this->whenLoaded('department', fn() => new DepartmentResource($this->department)),
            'manager' => $this->whenLoaded('manager', fn() => [
                'id' => $this->manager->id,
                'full_name' => "{$this->manager->first_name} {$this->manager->last_name}",
                'email' => $this->manager->email,
            ]),
            'role' => $this->roles->first()?->name ?? 'employee',
            'roles' => $this->whenLoaded('roles', fn() => $this->roles->map(fn($r) => [
                'id' => $r->id,
                'name' => $r->name,
            ])),
            'effective_permissions' => $this->getEffectivePermissions(),
        ];
    }
}
