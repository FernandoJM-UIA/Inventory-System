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
        // 1. Prioritize native columns (Modern Format)
        $metadata  = $this->metadata;
        $userNotes = $this->notes;

        // 2. Backward Compatibility: Parse legacy pipe format if metadata is empty
        if (empty($metadata)) {
            $parts = explode(' | ', $this->notes ?? '');
            
            if (count($parts) >= 2) {
                // Legacy metadata found in part 2
                $decoded = json_decode(trim($parts[1]), true);
                if (json_last_error() === JSON_ERROR_NONE) {
                    $metadata = $decoded;
                    
                    // User notes found in part 3 OR inside the metadata array
                    $userNotes = isset($parts[2]) ? trim($parts[2]) : ($metadata['notes'] ?? null);
                }
            }
        }

        // 3. Metadata Fallback: If notes are still empty, check inside metadata (Transition period)
        if (empty($userNotes) && !empty($metadata)) {
            $userNotes = $metadata['notes'] ?? null;
        }

        // 4. CLEAN METADATA: metadata MUST contain ONLY system-generated data
        if (is_array($metadata)) {
            unset($metadata['notes']);
            unset($metadata['user_notes']);
        }

        // Resolve Type, Title and Description
        $ui = $this->resolveUISemantics($this->action, $metadata);

        $assignedTo = $this->resolveAssignedTo($metadata);

        return [
            'id'                => $this->id,
            'action'            => $this->action, // Original raw action
            'type'              => $ui['type'],
            'title'             => $ui['title'],
            'description'       => $ui['description'],
            'notes'             => $userNotes, // Pure user input
            'assigned_to'       => $assignedTo,
            'metadata'          => $this->enrichMetadata($metadata, $assignedTo),
            'raw_notes'         => $this->notes,
            'asset_name'        => $this->relationLoaded('asset') && $this->asset ? $this->asset->name : null,
            'performed_by'      => $this->relationLoaded('user') && $this->user ? [
                'id'        => $this->user->id,
                'full_name' => "{$this->user->first_name} {$this->user->last_name}",
                'email'     => $this->user->email,
            ] : null,
            'timestamp'         => $this->created_at instanceof \Carbon\Carbon
                ? $this->created_at->toIso8601String()
                : $this->created_at,
        ];
    }

    /**
     * Ensure metadata has assigned_to_id and assigned_to_name for consistency
     */
    private function enrichMetadata(?array $metadata, ?array $assignedTo): array
    {
        $metadata = $metadata ?? [];
        if ($assignedTo) {
            $metadata['assigned_to_id'] = $metadata['assigned_to_id'] ?? $assignedTo['id'];
            $metadata['assigned_to_name'] = $metadata['assigned_to_name'] ?? $assignedTo['full_name'];
        }
        return $metadata;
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
                
                if ($newStatus === 'assigned') {
                    $targetName = $this->getTargetUserName($metadata);
                    return [
                        'type'        => 'assignment',
                        'title'       => 'Assigned',
                        'description' => $targetName ? "Assigned to {$targetName}" : 'Assigned',
                    ];
                }

                if ($newStatus === 'available' && $oldStatus === 'assigned') {
                    return [
                        'type'        => 'return',
                        'title'       => 'Available',
                        'description' => 'Asset returned to stock',
                    ];
                }

                if ($newStatus === 'maintenance') {
                    return [
                        'type'        => 'maintenance',
                        'title'       => 'Maintenance',
                        'description' => 'Sent for technical service',
                    ];
                }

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
                    'type'        => 'return',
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
                    'type'        => 'maintenance',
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
        $id = $metadata['assigned_to_id'] ?? null;
        if (!$id && $this->relationLoaded('targetUser') && $this->targetUser) {
            $id = $this->targetUser->id;
        }

        if (!$id) {
            return null; // Return null if no ID exists (not an assignment)
        }

        $fullName = null;

        if (isset($metadata['assigned_to_name']) && !empty($metadata['assigned_to_name']) && $metadata['assigned_to_name'] !== 'Unknown User') {
            $fullName = $metadata['assigned_to_name'];
        } elseif ($this->relationLoaded('targetUser') && $this->targetUser) {
            $fullName = "{$this->targetUser->first_name} {$this->targetUser->last_name}";
        }

        return [
            'id'        => $id,
            'full_name' => $fullName ?? 'Unknown User',
        ];
    }

    /**
     * Helper to get target user name from relation or metadata
     */
    private function getTargetUserName(?array $metadata): ?string
    {
        if (isset($metadata['assigned_to_name']) && !empty($metadata['assigned_to_name']) && $metadata['assigned_to_name'] !== 'Unknown User') {
            return $metadata['assigned_to_name'];
        }

        if ($this->relationLoaded('targetUser') && $this->targetUser) {
            return "{$this->targetUser->first_name} {$this->targetUser->last_name}";
        }
        
        return null;
    }
}
