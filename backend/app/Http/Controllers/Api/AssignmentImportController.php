<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AssignmentImportSession;
use App\Services\AssignmentReconciliationService;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class AssignmentImportController extends Controller
{
    protected $reconciliationService;

    public function __construct(AssignmentReconciliationService $reconciliationService)
    {
        $this->reconciliationService = $reconciliationService;
    }

    /**
     * Start a new assignment import session.
     */
    public function store(Request $request): JsonResponse
    {
        $request->validate([
            'items' => 'required|array',
        ]);

        $reconciliationResults = $this->reconciliationService->reconcile($request->all());

        $session = AssignmentImportSession::create([
            'user_id' => $request->user()->id,
            'status' => 'pending',
            'raw_payload' => $request->all(),
            'reconciled_data' => $reconciliationResults['data'],
            'stats' => $reconciliationResults['stats'],
        ]);

        return response()->json([
            'message' => 'Import session created',
            'session' => $session
        ], 201);
    }

    /**
     * Get the current state of an import session.
     */
    public function show(AssignmentImportSession $session): JsonResponse
    {
        return response()->json($session);
    }

    /**
     * Update the draft data in the session (e.g. fixing emails or descriptions).
     */
    public function update(Request $request, AssignmentImportSession $session): JsonResponse
    {
        if ($session->status !== 'pending') {
            return response()->json(['message' => 'Only pending sessions can be updated'], 422);
        }

        $request->validate([
            'reconciled_data' => 'required|array',
        ]);

        // RE-RUN RECONCILIATION: This clears fixed errors and re-resolves IDs
        $reconciliationResults = $this->reconciliationService->revalidate($request->input('reconciled_data'));

        $session->update([
            'reconciled_data' => $reconciliationResults['data'],
            'stats' => $reconciliationResults['stats'],
        ]);

        return response()->json([
            'message' => 'Session updated and re-validated',
            'session' => $session
        ]);
    }

    /**
     * Discard an import session.
     */
    public function destroy(AssignmentImportSession $session): JsonResponse
    {
        $session->delete();
        return response()->json(['message' => 'Session discarded']);
    }

    /**
     * Finalize and execute the import.
     */
    public function commit(AssignmentImportSession $session, \App\Services\AssignmentCommitService $commitService, Request $request): JsonResponse
    {
        try {
            $report = $commitService->commit($session, $request->user());

            return response()->json([
                'message' => 'Import committed successfully',
                'report' => $report
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'message' => 'Commit failed: ' . $e->getMessage()
            ], 422);
        }
    }

    private function calculateStats(array $reconciledData): array
    {
        $stats = [
            'total_users' => 0,
            'new_users' => 0,
            'existing_users' => 0,
            'total_assets' => 0,
            'new_assets' => 0,
            'existing_assets' => 0,
            'blocking_errors' => 0,
        ];

        foreach ($reconciledData as $group) {
            $stats['total_users']++;
            if ($group['user']['is_new']) $stats['new_users']++;
            else $stats['existing_users']++;
            
            if (!empty($group['user']['errors'])) $stats['blocking_errors'] += count($group['user']['errors']);

            foreach ($group['assets'] as $asset) {
                $stats['total_assets']++;
                if ($asset['is_new']) $stats['new_assets']++;
                else $stats['existing_assets']++;

                if (!empty($asset['errors'])) $stats['blocking_errors'] += count($asset['errors']);
            }
        }

        return $stats;
    }
}
