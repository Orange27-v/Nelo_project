<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\LedgerAccount;
use App\Models\LedgerEntry;
use App\Models\LedgerTransaction;
use App\Support\Money;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

/**
 * The only way money moves. Everything else in the application calls this.
 *
 * Four guarantees, all of them load-bearing:
 *
 *  1. **Balanced.** Debits equal credits or nothing is written. This is what
 *     keeps the sum of every balance in the system at zero.
 *  2. **Idempotent.** A replayed webhook or a retried job carrying the same
 *     key returns the original transaction instead of writing a second one.
 *  3. **Serialised.** Accounts are locked before they are read, in a fixed
 *     order, so two concurrent movements against the same wallet cannot both
 *     decide there is enough money.
 *  4. **Solvent.** A customer or merchant wallet is never allowed below zero.
 */
final class PostTransaction
{
    /**
     * @param  Leg[]  $legs
     * @param  array<string, mixed>  $metadata
     */
    public function __invoke(
        string $type,
        array $legs,
        string $idempotencyKey,
        ?Model $reference = null,
        array $metadata = [],
    ): LedgerTransaction {
        $this->assertBalanced($legs);

        return DB::transaction(function () use ($type, $legs, $idempotencyKey, $reference, $metadata) {
            // Idempotency first, before any lock is taken: a replay should be
            // cheap and should not queue behind the accounts it would have
            // touched.
            $existing = LedgerTransaction::where('idempotency_key', $idempotencyKey)->first();

            if ($existing !== null) {
                return $existing;
            }

            $accounts = $this->lockAccounts($legs);
            $movements = $this->totalPerAccount($legs);

            foreach ($movements as $accountId => $movement) {
                $account = $accounts[$accountId];
                $after = $account->balance()->plus($movement);

                if ($after->isNegative() && ! $account->kind->allowsNegative()) {
                    throw InsufficientFunds::in($account, $movement->absolute());
                }
            }

            $transaction = LedgerTransaction::create([
                'type' => $type,
                'idempotency_key' => $idempotencyKey,
                'reference_type' => $reference?->getMorphClass(),
                'reference_id' => $reference?->getKey(),
                'metadata' => $metadata ?: null,
                'created_at' => now(),
            ]);

            foreach ($legs as $leg) {
                $account = $accounts[$leg->account->id];

                // Applied leg by leg so `balance_after_kobo` reads as a real
                // running balance on a statement, even when one transaction
                // touches the same account twice.
                $account->balance_kobo += $leg->signedAmount()->kobo;

                LedgerEntry::create([
                    'transaction_id' => $transaction->id,
                    'account_id' => $account->id,
                    'direction' => $leg->direction,
                    'amount_kobo' => $leg->amount->kobo,
                    'balance_after_kobo' => $account->balance_kobo,
                    'created_at' => now(),
                ]);
            }

            foreach ($accounts as $account) {
                $account->save();
            }

            return $transaction;
        });
    }

    /**
     * @param  Leg[]  $legs
     */
    private function assertBalanced(array $legs): void
    {
        if ($legs === []) {
            throw UnbalancedTransaction::empty();
        }

        $debits = Money::zero();
        $credits = Money::zero();

        foreach ($legs as $leg) {
            $leg->isDebit()
                ? $debits = $debits->plus($leg->amount)
                : $credits = $credits->plus($leg->amount);
        }

        if (! $debits->equals($credits)) {
            throw UnbalancedTransaction::mismatch($debits, $credits);
        }
    }

    /**
     * Lock every account this touches, ordered by id.
     *
     * The order is the point. Two transfers between the same pair of accounts
     * in opposite directions will deadlock if each grabs its own first, and
     * under load that is not a rare event — a sync clearing while the merchant
     * tops up is exactly that shape. Sorting gives every caller the same
     * sequence, so one waits instead of both dying.
     *
     * @param  Leg[]  $legs
     * @return array<int, LedgerAccount>
     */
    private function lockAccounts(array $legs): array
    {
        $ids = collect($legs)->map(fn (Leg $leg) => $leg->account->id)->unique()->sort()->values();

        return LedgerAccount::whereIn('id', $ids)
            ->orderBy('id')
            ->lockForUpdate()
            ->get()
            ->keyBy('id')
            ->all();
    }

    /**
     * Net movement per account, so an account touched twice is checked once
     * against its final position rather than an intermediate one.
     *
     * @param  Leg[]  $legs
     * @return array<int, Money>
     */
    private function totalPerAccount(array $legs): array
    {
        $totals = [];

        foreach ($legs as $leg) {
            $id = $leg->account->id;

            $totals[$id] = isset($totals[$id])
                ? $totals[$id]->plus($leg->signedAmount())
                : $leg->signedAmount();
        }

        return $totals;
    }
}
