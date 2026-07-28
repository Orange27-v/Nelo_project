<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Support\Money;

/**
 * What reconciliation found. Rendered in the admin panel and asserted in tests.
 */
final class ReconciliationReport
{
    /** @param array<int, array<string, mixed>> $drifted */
    public function __construct(
        public readonly array $drifted,
        public readonly Money $total,
        public readonly int $accountsChecked,
    ) {}

    /**
     * The books are sound: nothing drifted, and everything sums to zero.
     *
     * A non-zero total means money was created or destroyed somewhere, which
     * a balanced transaction cannot do — so it points at a write that did not
     * go through PostTransaction.
     */
    public function isSound(): bool
    {
        return $this->drifted === [] && $this->total->isZero();
    }

    public function summary(): string
    {
        if ($this->isSound()) {
            return "{$this->accountsChecked} accounts reconciled, sum zero.";
        }

        $parts = [];

        if ($this->drifted !== []) {
            $parts[] = count($this->drifted).' account(s) drifted from their entries';
        }

        if (! $this->total->isZero()) {
            $parts[] = 'the ledger sums to '.$this->total->format().' instead of zero';
        }

        return ucfirst(implode('; ', $parts)).'.';
    }
}
