<?php

declare(strict_types=1);

namespace App\Domain\Payments;

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Models\Payout;
use Illuminate\Support\Facades\DB;

/**
 * The transfer did not arrive: give the money back.
 *
 * A compensating credit, not a deletion of the original debit. The ledger is
 * append-only, so the customer's statement shows the withdrawal and then the
 * refund — which is also what they will see on their bank statement, and the
 * two agreeing is the point.
 */
final class RefundFailedPayout
{
    public function __construct(
        private readonly PostTransaction $post,
        private readonly Wallet $wallet,
    ) {}

    public function __invoke(Payout $payout, string $status, ?string $reason = null): bool
    {
        $refunded = DB::transaction(function () use ($payout, $status, $reason) {
            $fresh = Payout::whereKey($payout->id)->lockForUpdate()->first();

            // Only an open payout can fail. One already marked failed has had
            // its money returned, and returning it twice would mint money.
            if ($fresh === null || ! $fresh->isOpen()) {
                return null;
            }

            $fresh->forceFill([
                'status' => $status,
                'failure_reason' => $reason,
                'completed_at' => now(),
            ])->save();

            return $fresh;
        });

        if ($refunded === null) {
            return false;
        }

        $transaction = ($this->post)(
            type: 'payout.refund',
            legs: [
                Leg::debit($this->wallet->settlement(), $refunded->amount()),
                Leg::credit($this->wallet->forUser($refunded->user), $refunded->amount()),
            ],
            idempotencyKey: "payout:{$refunded->id}:refund",
            reference: $refunded,
        );

        $refunded->forceFill(['reversal_transaction_id' => $transaction->id])->save();

        return true;
    }
}
