<?php

namespace App\Services;

class AssetStatusTransitionService
{
    /**
     * Defines which source statuses are allowed for each target status.
     *
     * ASSIGN      → only from: available
     * AVAILABLE   → only from: assigned, maintenance, lost
     * MAINTENANCE → only from: available, assigned
     * LOST        → only from: available, assigned, maintenance
     *
     * @var array<string, string[]>
     */
    private const VALID_TRANSITIONS = [
        'assigned'    => ['available'],
        'available'   => ['assigned', 'maintenance', 'lost'],
        'maintenance' => ['available', 'assigned'],
        'lost'        => ['available', 'assigned', 'maintenance'],
    ];

    /**
     * Returns the list of source statuses valid for a given target status.
     */
    public static function allowedSourceStatuses(string $targetStatus): array
    {
        return self::VALID_TRANSITIONS[$targetStatus] ?? [];
    }

    /**
     * Returns whether the transition from $currentStatus → $targetStatus is valid.
     */
    public static function isValidTransition(?string $currentStatus, string $targetStatus): bool
    {
        $currentStatus = $currentStatus ?? 'available';
        // Same status is caught by the no-op guard before this is called
        $allowed = self::allowedSourceStatuses($targetStatus);

        if (empty($allowed)) {
            // Unknown target status — let it pass; the request validator handles enum
            return true;
        }

        return in_array($currentStatus, $allowed, true);
    }

    /**
     * Returns a human-readable error message for an invalid transition.
     */
    public static function invalidTransitionMessage(?string $from, string $to): string
    {
        $from = $from ?? 'available';
        $allowed = self::allowedSourceStatuses($to);

        if (empty($allowed)) {
            return "Unknown target status '{$to}'.";
        }

        $allowedStr = implode(', ', array_map(fn($s) => "'{$s}'", $allowed));
        return "Cannot transition asset from '{$from}' to '{$to}'. "
             . "Only assets with status {$allowedStr} can be set to '{$to}'.";
    }
}
