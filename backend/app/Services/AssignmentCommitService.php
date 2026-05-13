<?php

namespace App\Services;

use App\Models\AssignmentImportSession;
use App\Models\User;
use App\Models\Asset;
use App\Models\Category;
use App\Models\Department;
use App\Models\Building;
use App\Models\Level;
use App\Models\Location;
use App\Models\UnitOfMeasure;
use App\Services\AssetService;
use App\Services\UserService;
use App\Services\LookupService;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AssignmentCommitService
{
    protected $assetService;
    protected $userService;
    protected $lookupService;

    public function __construct(
        AssetService $assetService,
        UserService $userService,
        LookupService $lookupService
    ) {
        $this->assetService = $assetService;
        $this->userService = $userService;
        $this->lookupService = $lookupService;
    }

    /**
     * Execute the commit process for an import session.
     */
    public function commit(AssignmentImportSession $session, User $actor): array
    {
        if ($session->status !== 'pending') {
            throw new \Exception('Only pending sessions can be committed.');
        }

        // PRE-COMMIT VALIDATION: Ensure no blocking errors remain
        if (($session->stats['blocking_errors'] ?? 0) > 0) {
            throw new \Exception('Cannot commit session with blocking errors. Please resolve them in the preview screen.');
        }

        $report = [
            'users_created' => 0,
            'assets_created' => 0,
            'assets_reassigned' => 0,
            'categories_created' => 0,
            'departments_created' => 0,
            'locations_created' => 0,
            'processed_items' => 0,
            'failed_items' => 0,
            'warnings_count' => 0,
        ];

        $reconciledData = $session->reconciled_data;

        DB::transaction(function () use ($session, $actor, $reconciledData, &$report) {
            foreach (array_chunk($reconciledData, 50) as $chunk) {
                foreach ($chunk as $group) {
                    try {
                        $this->processGroup($group, $actor, $report);
                        $report['processed_items']++;
                    } catch (\Exception $e) {
                        throw new \Exception("Commit failed at item '{$group['user']['name']}': " . $e->getMessage());
                    }
                }
            }

            $session->update([
                'status' => 'completed',
                'stats' => array_merge($session->stats, $report)
            ]);
        });

        return $report;
    }

    private function processGroup(array $group, User $actor, array &$report): void
    {
        $userData = $group['user'];
        
        // 1. Resolve/Create Department (STRICT ORDER: Master Data First)
        $department = null;
        if (!empty($userData['department_id'])) {
            $department = Department::find($userData['department_id']);
        }
        
        if (!$department && !empty($userData['department_name'])) {
            $isNew = !Department::where('name', 'ilike', trim($userData['department_name']))->exists();
            $department = $this->lookupService->findOrCreateByName(Department::class, $userData['department_name']);
            if ($isNew) $report['departments_created']++;
        }

        if (!$department) {
            throw new \Exception("Failed to resolve department for user '{$userData['name']}'");
        }

        // 2. Resolve/Create User
        $user = null;
        if ($userData['is_new']) {
            $tempPassword = Str::random(12);
            
            $user = $this->userService->createUser([
                'first_name' => $this->extractFirstName($userData['name']),
                'last_name' => $this->extractLastName($userData['name']),
                'email' => $userData['email'],
                'employee_number' => $userData['employee_number'],
                'department_id' => $department->id, // Guaranteed non-null now
                'password' => $tempPassword,
                'must_change_password' => true,
                'is_active' => true, // Make active for immediate use
                'role' => 'employee'
            ], $actor);
            $report['users_created']++;
        } else {
            $user = User::findOrFail($userData['id']);
        }

        // 3. Process Assets for this user
        foreach ($group['assets'] as $assetData) {
            // Resolve Master Data for Asset (STRICT ORDER)
            $category = !empty($assetData['category_id']) ? Category::find($assetData['category_id']) : null;
            if (!$category) {
                $category = $this->resolveMasterData(Category::class, $assetData['category_name'], $report, 'categories_created');
            }

            $location = !empty($assetData['location_id']) ? Location::find($assetData['location_id']) : null;
            if (!$location && !empty($assetData['location_name'])) {
                $location = $this->resolveMasterData(Location::class, $assetData['location_name'], $report, 'locations_created');
            }

            $unit = !empty($assetData['unit_id']) ? UnitOfMeasure::find($assetData['unit_id']) : null;
            if (!$unit) {
                $unit = $this->lookupService->findOrCreateByName(UnitOfMeasure::class, $assetData['unit_name'] ?? 'piece', ['abbreviation' => 'pc']);
            }

            $asset = null;
            if ($assetData['is_new']) {
                $asset = $this->assetService->createAsset([
                    'name' => $assetData['description'],
                    'uia_number' => $assetData['uia_number'],
                    'serial_number' => $assetData['serial_number'] ?? null,
                    'category_id' => $category?->id,
                    'location_id' => $location?->id,
                    'unit_of_measure_id' => $unit?->id,
                    'status' => 'available' 
                ], $actor);
                $report['assets_created']++;
            } else {
                $asset = Asset::findOrFail($assetData['existing_asset_id']);
                $report['assets_reassigned']++;
            }

            // 4. Perform Assignment via Status Transition
            $this->assetService->changeStatus(
                $asset,
                'assigned',
                $actor,
                'Imported via assignment batch.',
                'all', 
                [],    
                [
                    'assigned_to' => $user->id,
                    'notes' => 'Bulk import assignment'
                ]
            );
        }
    }

    private function resolveMasterData(string $model, ?string $name, array &$report, string $reportKey)
    {
        if (empty($name)) return null;
        $isNew = !$model::where('name', 'ilike', trim($name))->exists();
        $instance = $this->lookupService->findOrCreateByName($model, $name);
        if ($isNew) $report[$reportKey]++;
        return $instance;
    }

    private function extractFirstName(string $fullName): string
    {
        $parts = explode(' ', trim($fullName));
        return $parts[0] ?? 'Unknown';
    }

    private function extractLastName(string $fullName): string
    {
        $parts = explode(' ', trim($fullName));
        if (count($parts) > 1) {
            array_shift($parts);
            return implode(' ', $parts);
        }
        return 'Imported';
    }
}
