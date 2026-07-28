<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\Business;
use App\Models\LedgerTransaction;
use App\Support\Money;
use Illuminate\Database\Eloquent\Model;

/**
 * The connection broke inside the window: give it back.
 *
 * The whole reserved amount returns to the merchant's spendable wallet,
 * including the platform's share. Nelo takes nothing from a connection that
 * did not hold — see the handbook, section 4.10.
 */
final class ReleaseHold
{
    public function __construct(
        private readonly PostTransaction $post,
        private readonly Wallet $wallet,
    ) {}

    public function __invoke(
        Business $business,
        Money $amount,
        string $idempotencyKey,
        ?Model $reference = null,
    ): LedgerTransaction {
        return ($this->post)(
            type: 'hold.release',
            legs: [
                Leg::debit($this->wallet->heldFor($business), $amount),
                Leg::credit($this->wallet->forBusiness($business), $amount),
            ],
            idempotencyKey: $idempotencyKey,
            reference: $reference,
        );
    }
}
