<?php

declare(strict_types=1);

namespace App\Domain\Payments;

use App\Domain\Ledger\InsufficientFunds;
use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Models\BankAccount;
use App\Models\Payout;
use App\Models\User;
use App\Services\Payments\PaystackClient;
use App\Support\Money;
use Illuminate\Support\Facades\DB;

/**
 * A customer withdrawing their earnings.
 *
 * The balance is debited **when the payout is requested**, not when it
 * settles. A transfer takes minutes to hours, and leaving the money spendable
 * for that window means the same ₦500 can be withdrawn twice. If the transfer
 * later fails, a compensating credit puts it back — which is what append-only
 * means in practice: you reverse, you do not erase.
 *
 * Every bound checked here exists only because this class checks it. Paystack
 * will send whatever it is handed.
 */
final class RequestPayout
{
    public function __construct(
        private readonly PostTransaction $post,
        private readonly Wallet $wallet,
    ) {}

    /** @throws PayoutException|InsufficientFunds */
    public function __invoke(User $user, BankAccount $account, Money $amount): Payout
    {
        $this->assertAllowed($user, $account, $amount);

        return DB::transaction(function () use ($user, $account, $amount) {
            $reference = PaystackClient::reference('NELO_PO');

            /*
             * Above the threshold a human releases it. Large withdrawals are
             * where fraud shows up, and doc.md:1934 asks for a review queue
             * with an "under review" state the app can render rather than a
             * silent delay.
             */
            $needsApproval = $amount->greaterThan(
                Money::fromKobo((int) config('nelo.withdrawal.auto_approve_below_kobo'))
            );

            $payout = Payout::create([
                'user_id' => $user->id,
                'bank_account_id' => $account->id,
                'amount_kobo' => $amount->kobo,
                'status' => $needsApproval ? Payout::PENDING_APPROVAL : Payout::QUEUED,
                'reference' => $reference,
                'requested_at' => now(),
            ]);

            // Debited now, whether or not a human still has to release it —
            // money earmarked for a withdrawal is not spendable, and an
            // approval queue that leaves it spendable is not a control.
            $transaction = ($this->post)(
                type: 'payout.request',
                legs: [
                    Leg::debit($this->wallet->forUser($user), $amount),
                    Leg::credit($this->wallet->settlement(), $amount),
                ],
                idempotencyKey: "payout:{$payout->id}:debit",
                reference: $payout,
            );

            $payout->forceFill(['ledger_transaction_id' => $transaction->id])->save();

            return $payout;
        });
    }

    private function assertAllowed(User $user, BankAccount $account, Money $amount): void
    {
        if ($account->user_id !== $user->id) {
            throw PayoutException::accountNotYours();
        }

        if (! $account->isPayable()) {
            throw PayoutException::accountNotPayable();
        }

        $minimum = Money::fromKobo((int) config('nelo.withdrawal.min_kobo'));
        $maximum = Money::fromKobo((int) config('nelo.withdrawal.max_kobo'));

        if ($amount->lessThan($minimum)) {
            throw PayoutException::belowMinimum($minimum);
        }

        if ($amount->greaterThan($maximum)) {
            throw PayoutException::aboveMaximum($maximum);
        }

        // One at a time. Two in flight is how a balance check passes twice
        // against money that is already spoken for.
        if (Payout::where('user_id', $user->id)
            ->whereIn('status', [Payout::PENDING_APPROVAL, Payout::QUEUED, Payout::PROCESSING])
            ->exists()
        ) {
            throw PayoutException::alreadyInFlight();
        }

        $this->assertWithinDailyLimit($user, $amount);
    }

    private function assertWithinDailyLimit(User $user, Money $amount): void
    {
        $limit = Money::fromKobo((int) config('nelo.withdrawal.daily_max_kobo'));

        // Failed and reversed payouts do not count: the customer never got
        // that money, so holding it against their limit would punish them for
        // the bank's problem.
        $today = Money::fromKobo((int) Payout::where('user_id', $user->id)
            ->whereDate('requested_at', today())
            ->whereNotIn('status', [Payout::FAILED, Payout::REVERSED])
            ->sum('amount_kobo'));

        if ($today->plus($amount)->greaterThan($limit)) {
            throw PayoutException::dailyLimitReached($limit->minus($today));
        }
    }
}
