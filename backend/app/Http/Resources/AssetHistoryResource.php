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
        $description = $rawNotes;
        $metadata = null;
        $userNotes = null;

        // Pattern logic: "Action Description | {json_metadata} | Optional User Comment"
        $parts = explode(' | ', $rawNotes);
        
        if (count($parts) >= 2) {
            $description = trim($parts[0]);
            $jsonPart = trim($parts[1]);

            $decoded = json_decode($jsonPart, true);
            if (json_last_error() === JSON_ERROR_NONE) {
                $metadata = $decoded;
            }

            // Capture optional user notes if they follow the second pipe
            if (count($parts) >= 3) {
                $userNotes = trim($parts[2]);
            }
        }

        // Resolve Title and Description if action matches patterns
        $resolver = $this->resolveUIStrings($this->action, $metadata);

        return [
            'id'           => $this->id,
            'action'       => $this->action,
            'title'        => $resolver['title'],
            'description'  => $resolver['description'] ?: $description, // Use resolved description or fallback to parsed text
            'notes'        => $userNotes, // Meaningful user notes (stripped of system metadata junk)
            'raw_notes'    => $rawNotes,  // Preserve legacy field just in case
            'metadata'     => $metadata,
            'performed_by' => $this->relationLoaded('user') && $this->user ? [
                'id'        => $this->user->id,
                'full_name' => "{$this->user->first_name} {$this->user->last_name}",
                'email'     => $this->user->email,
            ] : null,
            'timestamp'    => $this->created_at?->toIso8601String(),
        ];
    }

    /**
     * Resolve Title and Description for UI
     */
    private function resolveUIStrings(string $action, ?array $metadata): array
    {
        switch ($action) {
            case 'status_changed':
                $old = $metadata['old_status'] ?? 'unknown';
                $new = $metadata['new_status'] ?? 'unknown';
                return [
                    'title'       => "Status Updated to " . ucfirst($new),
                    'description' => "Changed from " . ucfirst($old) . " to " . ucfirst($new),
                ];

            case 'assigned':
                $userName = $metadata['assigned_to_name'] ?? 'someone';
                return [
                    'title'       => "Assigned to {$userName}",
                    'description' => "Asset assignment created",
                ];

            case 'returned':
                return [
                    'title'       => "Asset Returned",
                    'description' => "Returned to inventory by user",
                ];

            case 'created':
                return [
                    'title'       => "Asset Registered",
                    'description' => "Initial entry in the inventory system",
                ];

            case 'maintenance':
                return [
                    'title'       => "Maintenance Order",
                    'description' => "Asset sent for technical evaluation",
                ];

            case 'updated':
                return [
                    'title'       => "Asset Details Modified",
                    'description' => "Inventory information was updated",
                ];

            case 'deleted':
                return [
                    'title'       => "Asset Retired",
                    'description' => "Asset removed from active registry",
                ];

            default:
                return [
                    'title'       => ucfirst(str_replace('_', ' ', $action)),
                    'description' => null,
                ];
        }
    }
}
