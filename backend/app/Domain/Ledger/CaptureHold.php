<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\Business;
use App\Models\LedgerTransaction;
use App\Models\User;
use App\Support\Money;
use Illuminate\Database\Eloquent\Model;

/**
 * The connection held: pay it out.
 *
 * The held amount splits between the customer and the platform in one balanced
 * movement, so there is no instant at which the money has left the hold but not
 * yet arrived — a crash halfway cannot strand it.
 *
 * This is the only action in the system that credits a customer's balance.
 */
final class CaptureHold
{
    public function __construct(
        private readonly PostTransaction $post,
        private readonly Wallet $wallet,
    ) {}

    public function __invoke(
        Business $business,
        User $user,
        Money $reward,
        Money $platformFee,
        string $idempotencyKey,
        ?Model $reference = null,
    ): LedgerTransaction {
        return ($this->post)(
            type: 'hold.capture',
            legs: [
                Leg::debit($this->wallet->heldFor($business), $reward->plus($platformFee)),
                Leg::credit($this->wallet->forUser($user), $reward),
                Leg::credit($this->wallet->platformRevenue(), $platformFee),
            ],
            idempotencyKey: $idempotencyKey,
            reference: $reference,
        );
    }
}
