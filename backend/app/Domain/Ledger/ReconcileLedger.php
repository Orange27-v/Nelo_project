<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\LedgerAccount;
use App\Support\Money;

/**
 * Checks the ledger against itself.
 *
 * Two questions, both of which should always answer "yes":
 *
 *  1. Does every cached balance match the entries it was derived from?
 *  2. Do all the balances in the system sum to zero?
 *
 * It reports drift; it never repairs it. A balance that disagrees with its own
 * entries means something wrote to this ledger outside PostTransaction, and
 * silently correcting the number would hide the bug that produced it — while
 * leaving the money wrong in whichever direction the bug chose.
 */
final class ReconcileLedger
{
    public function __invoke(): ReconciliationReport
    {
        $drifted = [];
        $total = Money::zero();

        LedgerAccount::query()->chunkById(200, function ($accounts) use (&$drifted, &$total) {
            foreach ($accounts as $account) {
                $cached = $account->balance();
                $computed = $account->computedBalance();

                if (! $cached->equals($computed)) {
                    $drifted[] = [
                        'account_id' => $account->id,
                        'kind' => $account->kind->value,
                        'owner_type' => $account->owner_type,
                        'owner_id' => $account->owner_id,
                        'cached_kobo' => $cached->kobo,
                        'computed_kobo' => $computed->kobo,
                        'difference_kobo' => $cached->minus($computed)->kobo,
                    ];
                }

                // Summed from the entries, not the cache: a report built on
                // the numbers it is checking would agree with itself.
                $total = $total->plus($computed);
            }
        });

        return new ReconciliationReport(
            drifted: $drifted,
            total: $total,
            accountsChecked: LedgerAccount::count(),
        );
    }
}
