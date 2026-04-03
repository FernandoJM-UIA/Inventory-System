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
        return [
            'id' => $this->id,
            'name' => $this->name,
            'serial_number' => $this->serial_number,
            'uia_number' => $this->uia_number,
            'image_url' => $this->image_url,
            'status' => $this->status,
            'note' => $this->note,
            'category' => $this->whenLoaded('category', function () {
                return ['id' => $this->category->id, 'name' => $this->category->name];
            }),
            'location' => $this->whenLoaded('location', function () {
                return ['id' => $this->location->id, 'name' => $this->location->name];
            }),
            'unit_of_measure' => $this->whenLoaded('unitOfMeasure', function () {
                return ['id' => $this->unitOfMeasure->id, 'name' => $this->unitOfMeasure->name];
            }),
            // Use this.created_at directly, assuming $this represents the model 
            // inside resource methods
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
