<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class LevelResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'level_number' => $this->level_number,
            'building_id' => $this->building_id,
            'building' => $this->whenLoaded('building', fn() => new BuildingResource($this->building)),
        ];
    }
}
