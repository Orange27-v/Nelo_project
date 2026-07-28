<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\Business;
use App\Models\LedgerTransaction;
use App\Support\Money;
use Illuminate\Database\Eloquent\Model;

/**
 * Reserve money out of a merchant's wallet.
 *
 * Called the moment a sync confirms. The merchant can no longer spend it and
 * the customer has not earned it — it waits out the clearance window in the
 * held account, and CaptureHold or ReleaseHold decides where it goes.
 *
 * Reserving here rather than charging is what makes the position coherent: the
 * business is committing to pay for a connection that holds, not paying for a
 * contact. It also stops a merchant queueing more syncs than their wallet can
 * cover, which charging-at-clearance alone would allow.
 */
final class PlaceHold
{
    public function __construct(
        private readonly PostTransaction $post,
        private readonly Wallet $wallet,
    ) {}

    /** @throws InsufficientFunds when the wallet does not cover it */
    public function __invoke(
        Business $business,
        Money $amount,
        string $idempotencyKey,
        ?Model $reference = null,
    ): LedgerTransaction {
        return ($this->post)(
            type: 'hold.place',
            legs: [
                Leg::debit($this->wallet->forBusiness($business), $amount),
                Leg::credit($this->wallet->heldFor($business), $amount),
            ],
            idempotencyKey: $idempotencyKey,
            reference: $reference,
        );
    }
}
