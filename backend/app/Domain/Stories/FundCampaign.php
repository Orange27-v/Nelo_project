<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Domain\Ledger\PlaceHold;
use App\Models\Story;
use App\Models\StoryCampaign;
use App\Models\ViewRate;
use App\Support\Money;
use Illuminate\Support\Facades\DB;

/**
 * Put a budget behind a story.
 *
 * The whole budget leaves the merchant's spendable wallet now, exactly as a
 * sync price does when a connection is accepted. That is what makes the promise
 * to viewers real: money that has already been set aside cannot be spent twice,
 * and a campaign can never owe more than was reserved for it.
 *
 * The rate is copied onto the campaign here. An administrator moving the rate
 * afterwards changes what the next campaign costs and never what this one
 * already agreed to.
 *
 * @throws \App\Domain\Ledger\InsufficientFunds when the wallet does not cover it
 */
final class FundCampaign
{
    public function __construct(private readonly PlaceHold $placeHold) {}

    public function __invoke(
        Story $story,
        Money $budget,
        ?Money $dailyBudget = null,
        ?\DateTimeInterface $endsAt = null,
    ): StoryCampaign {
        $rate = ViewRate::current();

        /*
         * The row and the hold in one transaction, so they cannot disagree.
         *
         * If the wallet will not cover the budget, PlaceHold throws and the
         * campaign never exists. The alternative — a committed campaign whose
         * hold failed — is an active campaign promising money nobody set aside,
         * which would pay viewers out of a hold that was never placed.
         */
        return DB::transaction(function () use ($story, $budget, $dailyBudget, $endsAt, $rate) {
            $campaign = StoryCampaign::create([
                'business_id' => $story->business_id,
                'story_id' => $story->id,
                'budget_kobo' => $budget->kobo,
                'spent_kobo' => 0,
                'daily_budget_kobo' => $dailyBudget?->kobo,
                'reward_kobo' => $rate->reward_kobo,
                'platform_fee_kobo' => $rate->platform_fee_kobo,
                'status' => StoryCampaign::ACTIVE,
                'starts_at' => now(),
                'ends_at' => $endsAt,
            ]);

            ($this->placeHold)(
                business: $story->business,
                amount: $budget,
                idempotencyKey: "campaign:{$campaign->id}:hold",
                reference: $campaign,
            );

            return $campaign;
        });
    }
}
