<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Domain\Ledger\ReleaseHold;
use App\Models\StoryCampaign;
use Illuminate\Support\Facades\DB;

/**
 * Gives a merchant back whatever their campaign did not spend.
 *
 * A campaign that ran out of time with money left is holding funds nobody can
 * ever earn. Until this runs, that money is invisible to the merchant — not
 * lost, but not spendable either, which looks the same from the dashboard.
 *
 * Only settles once. `settled_at` is the guard, checked under a lock, because
 * returning a remainder twice would mint money — the same reasoning as
 * RefundFailedPayout.
 *
 * Rewards still pending are deliberately left alone: their money must stay in
 * the hold until they clear. A campaign is only finished for this purpose once
 * nothing is still owed out of it.
 */
final class SettleFinishedCampaigns
{
    public function __construct(private readonly ReleaseHold $releaseHold) {}

    /** @return int how many campaigns were settled */
    public function __invoke(): int
    {
        $settled = 0;

        StoryCampaign::query()
            ->whereNull('settled_at')
            ->whereIn('status', [StoryCampaign::EXHAUSTED, StoryCampaign::ENDED])
            ->orderBy('id')
            ->chunkById(100, function ($campaigns) use (&$settled) {
                foreach ($campaigns as $campaign) {
                    if ($this->settle($campaign)) {
                        $settled++;
                    }
                }
            });

        return $settled;
    }

    /** Mark campaigns whose end date has passed, so they become settleable. */
    public function retireElapsed(): int
    {
        return StoryCampaign::query()
            ->where('status', StoryCampaign::ACTIVE)
            ->whereNotNull('ends_at')
            ->where('ends_at', '<=', now())
            ->update(['status' => StoryCampaign::ENDED]);
    }

    private function settle(StoryCampaign $campaign): bool
    {
        // Anything still pending is money that may yet be owed to a viewer.
        if ($campaign->viewRewards()->where('status', 'pending')->exists()) {
            return false;
        }

        $remainder = DB::transaction(function () use ($campaign) {
            $fresh = StoryCampaign::whereKey($campaign->id)->lockForUpdate()->first();

            if ($fresh === null || $fresh->settled_at !== null) {
                return null;
            }

            $fresh->forceFill(['settled_at' => now()])->save();

            return $fresh;
        });

        if ($remainder === null) {
            return false;
        }

        $unspent = $remainder->remaining();

        if ($unspent->kobo <= 0) {
            return true;
        }

        ($this->releaseHold)(
            business: $remainder->business,
            amount: $unspent,
            idempotencyKey: "campaign:{$remainder->id}:release",
            reference: $remainder,
        );

        return true;
    }
}
