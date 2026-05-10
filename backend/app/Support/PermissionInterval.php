<?php

namespace App\Support;

use Carbon\CarbonImmutable;

/**
 * Value object that encapsulates the temporal lifecycle of a single
 * permission interval row.
 *
 * All comparisons are performed with CarbonImmutable in the application
 * timezone (America/Mexico_City) to prevent mutable side-effects.
 */
final class PermissionInterval
{
    public readonly ?CarbonImmutable $validFrom;
    public readonly ?CarbonImmutable $validUntil;

    public function __construct(mixed $validFrom, mixed $validUntil)
    {
        $this->validFrom  = $validFrom  ? CarbonImmutable::parse($validFrom)  : null;
        $this->validUntil = $validUntil ? CarbonImmutable::parse($validUntil) : null;
    }

    /**
     * An interval is ACTIVE when:
     *   • valid_from is null OR has already passed
     *   • valid_until is null OR has not yet passed
     */
    public function isActive(): bool
    {
        $now = CarbonImmutable::now();

        $startedOrOpen  = is_null($this->validFrom)  || $this->validFrom->lte($now);
        $notEndedOrOpen = is_null($this->validUntil) || $this->validUntil->gte($now);

        return $startedOrOpen && $notEndedOrOpen;
    }

    /**
     * A SCHEDULED interval has a valid_from that is strictly in the future.
     */
    public function isScheduled(): bool
    {
        return $this->validFrom !== null && $this->validFrom->isFuture();
    }

    /**
     * An EXPIRED interval has a valid_until that is strictly in the past.
     */
    public function isExpired(): bool
    {
        return $this->validUntil !== null && $this->validUntil->isPast();
    }

    /**
     * Return human-readable status string.
     */
    public function status(): string
    {
        if ($this->isScheduled()) {
            return 'scheduled';
        }

        if ($this->isExpired()) {
            return 'expired';
        }

        return 'active';
    }

    /**
     * Build the canonical DB representation for idempotency checks.
     * NULL-safe: a null valid_from means "no lower bound".
     */
    public function normalizedFrom(): ?string
    {
        return $this->validFrom?->toDateTimeString();
    }

    public function normalizedUntil(): ?string
    {
        return $this->validUntil?->toDateTimeString();
    }
}
