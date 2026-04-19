<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AssetResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $base = [
            'id' => $this->id,
            'name' => $this->name,
            'serial_number' => $this->serial_number,
            'uia_number' => $this->uia_number,
            'image_url' => $this->image_url,
            'status' => $this->status,
            'notes' => $this->notes,
            'category' => $this->whenLoaded('category', function () {
                return ['id' => $this->category->id, 'name' => $this->category->name];
            }),
            'location' => $this->whenLoaded('location', function () {
                return ['id' => $this->location->id, 'name' => $this->location->name];
            }),
            'unit_of_measure' => $this->whenLoaded('unitOfMeasure', function () {
                return ['id' => $this->unitOfMeasure->id, 'name' => $this->unitOfMeasure->name];
            }),
            'assignments' => $this->whenLoaded('assignments', function () {
                return $this->assignments->map(fn ($a) => [
                    'id'              => $a->id,
                    'notes'           => $a->notes,
                    'return_deadline' => $a->return_deadline,
                    'assigned_at'     => $a->created_at?->toIso8601String(),
                    'returned_at'     => $a->returned_at,
                    'user'            => $a->relationLoaded('user') && $a->user ? [
                        'id'    => $a->user->id,
                        'email' => $a->user->email,
                        'name'  => "{$a->user->first_name} {$a->user->last_name}",
                    ] : null,
                ]);
            }),
            'history_logs' => $this->whenLoaded('historyLogs', function () {
                return $this->historyLogs->map(fn ($log) => [
                    'action'       => $log->action,
                    'notes'        => $log->notes,
                    'performed_by' => $log->relationLoaded('user') && $log->user
                        ? ['id' => $log->user->id, 'email' => $log->user->email]
                        : null,
                    'timestamp'    => $log->created_at?->toIso8601String(),
                ]);
            }),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];

        // ── Phase 3.1: Frontend mapping helpers ─────────────────────────
        // These are ALWAYS present to ensure contract stability
        $activeAssignment = null;
        if ($this->relationLoaded('assignments')) {
            $activeAssignment = $this->assignments->firstWhere('returned_at', null);
        }

        if ($activeAssignment) {
            $base['current_assignment'] = [
                'id'              => $activeAssignment->id,
                'notes'           => $activeAssignment->notes,
                'return_deadline' => $activeAssignment->return_deadline,
                'assigned_at'     => $activeAssignment->created_at?->toIso8601String(),
            ];

            if ($activeAssignment->relationLoaded('user') && $activeAssignment->user) {
                $base['assigned_to_user'] = [
                    'id'        => $activeAssignment->user->id,
                    'email'     => $activeAssignment->user->email,
                    'full_name' => "{$activeAssignment->user->first_name} {$activeAssignment->user->last_name}",
                ];
            } else {
                $base['assigned_to_user'] = null;
            }
        } else {
            $base['current_assignment'] = null;
            $base['assigned_to_user'] = null;
        }

        return $base;
    }
}
