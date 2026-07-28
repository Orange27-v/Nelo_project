<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Support\Money;
use LogicException;

/**
 * The debits did not equal the credits.
 *
 * A LogicException, not a domain error: this is never something a customer
 * did. It means a caller built a movement that would have created or destroyed
 * money, and the right outcome is a loud failure in development rather than a
 * ledger that no longer sums to zero.
 */
final class UnbalancedTransaction extends LogicException
{
    public static function mismatch(Money $debits, Money $credits): self
    {
        return new self(sprintf(
            'Unbalanced ledger transaction: %s debited, %s credited. The difference is %s.',
            $debits->format(),
            $credits->format(),
            $debits->minus($credits)->absolute()->format(),
        ));
    }

    public static function empty(): self
    {
        return new self('A ledger transaction must have at least two legs.');
    }
}
