<?php

namespace App\Services;

use App\Models\Asset;

class AssetService
{
    /**
     * Create a new Asset
     *
     * @param array $data
     * @return \App\Models\Asset
     */
    public function create(array $data)
    {
        return Asset::create($data);
    }
}
