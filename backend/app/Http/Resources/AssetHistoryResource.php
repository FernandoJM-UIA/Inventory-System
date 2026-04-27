<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AssetHistoryResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $rawNotes = $this->notes ?? '';
        $description = '';
        $metadata = null;
        $userNotes = '';

        // Parsing pattern: "Action Description | {json_metadata} | Optional User Comment"
        $parts = explode(' | ', $rawNotes);
        
        if (count($parts) >= 2) {
            $jsonPart = trim($parts[1]);
            $decoded = json_decode($jsonPart, true);
            if (json_last_error() === JSON_ERROR_NONE) {
                $metadata = $decoded;
            }

            if (count($parts) >= 3) {
                $userNotes = trim($parts[2]);
            }
        } else {
            // Fallback for logs without the pipe format
            $userNotes = $rawNotes;
        }

        // Resolve Type, Title and Description
        $ui = $this->resolveUISemantics($this->action, $metadata);

        return [
            'id'           => $this->id,
            'action'       => $this->action, // Original raw action
            'type'         => $ui['type'],
            'title'        => $ui['title'],
            'description'  => $ui['description'],
            'notes'        => $userNotes, // Pure user input
            'assigned_to'  => $this->resolveAssignedTo($metadata),
            'metadata'     => $metadata,
            'raw_notes'    => $rawNotes,
            'performed_by' => $this->relationLoaded('user') && $this->user ? [
                'id'        => $this->user->id,
                'full_name' => "{$this->user->first_name} {$this->user->last_name}",
                'email'     => $this->user->email,
            ] : null,
            'timestamp'    => $this->created_at?->toIso8601String(),
        ];
    }

    /**
     * Map raw actions to UI-friendly types, titles and descriptions
     */
    private function resolveUISemantics(string $action, ?array $metadata): array
    {
        switch ($action) {
            case 'status_changed':
                $newStatus = $metadata['new_status'] ?? 'unknown';
                $oldStatus = $metadata['old_status'] ?? null;
                
                $description = $oldStatus 
                    ? "Changed from " . ucfirst($oldStatus) . " to " . ucfirst($newStatus)
                    : "Status updated to " . ucfirst($newStatus);

                return [
                    'type'        => 'status',
                    'title'       => ucfirst($newStatus),
                    'description' => $description,
                ];

            case 'assigned':
                $targetName = $this->getTargetUserName($metadata);
                return [
                    'type'        => 'assignment',
                    'title'       => 'Assigned',
                    'description' => "Assigned to {$targetName}",
                ];

            case 'returned':
                return [
                    'type'        => 'assignment',
                    'title'       => 'Available',
                    'description' => 'Asset returned to stock',
                ];

            case 'updated':
                return [
                    'type'        => 'update',
                    'title'       => 'Asset Updated',
                    'description' => 'Inventory details modified',
                ];

            case 'created':
                return [
                    'type'        => 'creation',
                    'title'       => 'Created',
                    'description' => 'Registered into inventory',
                ];

            case 'maintenance':
                return [
                    'type'        => 'status',
                    'title'       => 'Maintenance',
                    'description' => 'Sent for technical service',
                ];

            default:
                return [
                    'type'        => 'other',
                    'title'       => ucfirst(str_replace('_', ' ', $action)),
                    'description' => null,
                ];
        }
    }

    /**
     * Resolve the user assigned in this log
     */
    private function resolveAssignedTo(?array $metadata): ?array
    {
        if ($this->relationLoaded('targetUser') && $this->targetUser) {
            return [
                'id'        => $this->targetUser->id,
                'full_name' => "{$this->targetUser->first_name} {$this->targetUser->last_name}",
            ];
        }

        if (isset($metadata['assigned_to_id'])) {
            return [
                'id'        => $metadata['assigned_to_id'],
                'full_name' => $metadata['assigned_to_name'] ?? 'Unknown User',
            ];
        }

        return null;
    }

    /**
     * Helper to get target user name from relation or metadata
     */
    private function getTargetUserName(?array $metadata): string
    {
        if ($this->relationLoaded('targetUser') && $this->targetUser) {
            return "{$this->targetUser->first_name} {$this->targetUser->last_name}";
        }
        
        return $metadata['assigned_to_name'] ?? 'User';
    }
}
