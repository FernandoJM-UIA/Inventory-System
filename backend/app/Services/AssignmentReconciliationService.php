<?php

namespace App\Services;

use App\Models\User;
use App\Models\Asset;
use App\Models\Category;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Location;
use App\Models\UnitOfMeasure;
use Illuminate\Support\Collection;

class AssignmentReconciliationService
{
    /**
     * Reconcile a raw import payload against the database.
     * 
     * @param array $payload
     * @return array
     */
    public function reconcile(array $payload): array
    {
        $items = $payload['items'] ?? [];
        $reconciledData = [];
        $stats = [
            'total_users' => 0,
            'new_users' => 0,
            'existing_users' => 0,
            'total_assets' => 0,
            'new_assets' => 0,
            'existing_assets' => 0,
            'blocking_errors' => 0,
        ];

        // Bulk fetch all relevant reference data for efficient lookup (O(N) vs O(N^2))
        $allUsers = User::all(['id', 'first_name', 'last_name', 'email', 'employee_number']);
        $allAssets = Asset::all(['id', 'uia_number', 'name']);
        $allCategories = Category::all(['id', 'name']);
        $allDepartments = Department::all(['id', 'name']);
        $allBuildings = Building::all(['id', 'name']);
        $allLevels = Level::all(['id', 'name']);
        $allLocations = Location::all(['id', 'name']);
        $allUnits = UnitOfMeasure::all(['id', 'name']);

        foreach ($items as $group) {
            $employeeName = $group['employee_name'] ?? 'Unknown';
            $employeeNumber = $group['employee_number'] ?? null;
            
            // 1. Reconcile User
            $userResult = $this->reconcileUser($group, $allUsers, $allDepartments);
            $reconciledGroup = [
                'user' => $userResult,
                'assets' => []
            ];

            $stats['total_users']++;
            if ($userResult['is_new']) $stats['new_users']++;
            else $stats['existing_users']++;
            
            if (!empty($userResult['errors'])) $stats['blocking_errors'] += count($userResult['errors']);

            // 2. Reconcile Assets in this group
            $groupAssets = $group['assets'] ?? [];
            foreach ($groupAssets as $assetData) {
                $assetResult = $this->reconcileAsset($assetData, $allAssets, $allCategories, $allBuildings, $allLevels, $allLocations, $allUnits);
                $reconciledGroup['assets'][] = $assetResult;

                $stats['total_assets']++;
                if ($assetResult['is_new']) $stats['new_assets']++;
                else $stats['existing_assets']++;

                if (!empty($assetResult['errors'])) $stats['blocking_errors'] += count($assetResult['errors']);
            }

            $reconciledData[] = $reconciledGroup;
        }

        return [
            'data' => $reconciledData,
            'stats' => $stats
        ];
    }

    /**
     * Re-run reconciliation on already reconciled data (useful for PATCH updates).
     */
    public function revalidate(array $reconciledData): array
    {
        // Transform reconciled structure back to input structure for re-processing
        $items = [];
        foreach ($reconciledData as $group) {
            $items[] = [
                'employee_name' => $group['user']['name'],
                'employee_number' => $group['user']['employee_number'],
                'email' => $group['user']['email'],
                'department_name' => $group['user']['department_name'],
                'assets' => array_map(fn($a) => [
                    'uia_number' => $a['uia_number'],
                    'description' => $a['description'],
                    'serial_number' => $a['serial_number'],
                    'category' => $a['category_name'],
                    'location' => $a['location_name'],
                    'unit_of_measure' => $a['unit_name'],
                ], $group['assets']),
                'temp_id' => $group['user']['temp_id'] ?? null,
            ];
        }

        return $this->reconcile(['items' => $items]);
    }

    private function reconcileUser(array $data, Collection $allUsers, Collection $allDepartments): array
    {
        $name = $data['employee_name'] ?? 'Unknown';
        $employeeNumber = $data['employee_number'] ?? null;
        $match = null;

        // Match by employee number
        if ($employeeNumber) {
            $match = $allUsers->firstWhere('employee_number', $employeeNumber);
        }

        // Fallback to name
        if (!$match) {
            $match = $allUsers->first(function ($user) use ($name) {
                $fullName = trim("{$user->first_name} {$user->last_name}");
                return strcasecmp($fullName, trim($name)) === 0;
            });
        }

        // NEW BUSINESS RULE: Default department for imports
        $defaultDeptName = "Fisica y Matematicas";
        $deptName = !empty($data['department_name']) ? $data['department_name'] : 
                    (!empty($data['department']) ? $data['department'] : $defaultDeptName);
        
        $deptMatch = $allDepartments->first(function ($d) use ($deptName) {
            return strcasecmp(trim($d->name), trim($deptName)) === 0;
        });

        if ($match) {
            return [
                'id' => $match->id,
                'name' => "{$match->first_name} {$match->last_name}",
                'email' => $match->email,
                'employee_number' => $match->employee_number,
                'department_id' => $match->department_id,
                'department_name' => $deptMatch?->name ?? $deptName,
                'temp_id' => $data['temp_id'] ?? null,
                'is_new' => false,
                'warnings' => [],
                'errors' => []
            ];
        }

        // New user
        $errors = [];
        if (empty($data['email'])) {
            $errors[] = 'Email is required for new users';
        }

        return [
            'id' => null,
            'name' => $name,
            'email' => $data['email'] ?? '',
            'employee_number' => $employeeNumber,
            'department_id' => $deptMatch?->id,
            'department_name' => $deptName,
            'temp_id' => $data['temp_id'] ?? null,
            'is_new' => true,
            'warnings' => [],
            'errors' => $errors
        ];
    }

    private function reconcileAsset(array $data, Collection $allAssets, Collection $allCategories, Collection $allBuildings, Collection $allLevels, Collection $allLocations, Collection $allUnits): array
    {
        $uiaNumber = $data['uia_number'] ?? '';
        $match = $allAssets->firstWhere('uia_number', $uiaNumber);

        // Reconciliation of Categories
        $catName = $data['category'] ?? '';
        $catMatch = $allCategories->first(function ($c) use ($catName) {
            return strcasecmp(trim($c->name), trim($catName)) === 0;
        });

        // Reconciliation of Locations
        $locName = !empty($data['location_name']) ? $data['location_name'] : ($data['location'] ?? '');
        $locMatch = $allLocations->first(function ($l) use ($locName) {
            if (empty($locName)) return false;
            return strcasecmp(trim($l->name), trim($locName)) === 0;
        });

        // Reconciliation of Units
        $unitName = $data['unit_of_measure'] ?? 'piece';
        $unitMatch = $allUnits->first(function ($u) use ($unitName) {
            return strcasecmp(trim($u->name), trim($unitName)) === 0;
        });

        $errors = [];
        if (empty($uiaNumber)) $errors[] = 'UIA Number is required';
        if (empty($data['description'])) $errors[] = 'Description is required';

        return [
            'uia_number' => $uiaNumber,
            'description' => $data['description'] ?? '',
            'serial_number' => $data['serial_number'] ?? '',
            'category_id' => $catMatch?->id,
            'category_name' => $catName,
            'location_id' => $locMatch?->id,
            'location_name' => $locName,
            'unit_id' => $unitMatch?->id,
            'unit_name' => $unitName,
            'is_new' => !$match,
            'existing_asset_id' => $match?->id,
            'is_duplicate' => (bool)$match,
            'errors' => $errors,
            'warnings' => $match ? ["Asset already exists. It will be re-assigned."] : []
        ];
    }
}
