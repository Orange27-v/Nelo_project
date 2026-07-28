<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\LedgerAccount;
use App\Support\Money;
use InvalidArgumentException;

/**
 * One side of a movement: this much, into or out of this account.
 *
 * Amounts are always positive; the direction carries the sign. Allowing a
 * negative amount would give two ways to express the same thing, and the
 * balance check would pass on a transaction that meant something else.
 */
final class Leg
{
    public const DEBIT = 'debit';

    public const CREDIT = 'credit';

    private function __construct(
        public readonly LedgerAccount $account,
        public readonly string $direction,
        public readonly Money $amount,
    ) {
        if (! $amount->isPositive()) {
            throw new InvalidArgumentException(
                'A ledger leg must be a positive amount; the direction carries the sign.'
            );
        }
    }

    /** Money leaving this account. */
    public static function debit(LedgerAccount $account, Money $amount): self
    {
        return new self($account, self::DEBIT, $amount);
    }

    /** Money arriving in this account. */
    public static function credit(LedgerAccount $account, Money $amount): self
    {
        return new self($account, self::CREDIT, $amount);
    }

    public function isDebit(): bool
    {
        return $this->direction === self::DEBIT;
    }

    /** What this does to the account's balance. */
    public function signedAmount(): Money
    {
        return $this->isDebit() ? $this->amount->negated() : $this->amount;
    }
}
