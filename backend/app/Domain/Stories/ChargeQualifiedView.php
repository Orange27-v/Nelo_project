<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Domain\Rewards\RewardStatus;
use App\Models\StoryCampaign;
use App\Models\StoryView;
use App\Models\StoryViewReward;
use App\Models\ViewRate;
use Illuminate\Support\Facades\DB;

/**
 * Somebody watched enough: commit the spend and open the reward.
 *
 * No money moves here. The whole budget was taken out of the merchant's wallet
 * when the campaign was funded, so what this does is decide that a slice of
 * that hold now belongs to a particular viewer — the ledger movement happens
 * when the reward clears, exactly as it does for a sync.
 *
 * `spent_kobo` moves now rather than at clearance. Waiting would let five days
 * of views commit against a budget that is already gone.
 *
 * Returns null when there is nothing to open: the campaign cannot pay, the view
 * already earned, or the viewer has hit their cap for the day. All three are
 * ordinary answers, not failures.
 */
final class ChargeQualifiedView
{
    public function __invoke(StoryView $view): ?StoryViewReward
    {
        $rate = ViewRate::current();

        if (! $rate->is_active) {
            return null;
        }

        return DB::transaction(function () use ($view, $rate) {
            /*
             * Locked before anything is read from it. Two viewers qualifying at
             * the same instant on the last of a budget must not both be told
             * there is room — this lock is what makes the budget a limit rather
             * than a suggestion.
             */
            $campaign = StoryCampaign::where('story_id', $view->story_id)
                ->lockForUpdate()
                ->first();

            if ($campaign === null || ! $campaign->isRunning()) {
                return null;
            }

            // The unique index on story_view_id is the real guarantee; this
            // just avoids throwing for the ordinary repeat heartbeat.
            if (StoryViewReward::where('story_view_id', $view->id)->exists()) {
                return null;
            }

            if ($this->overDailyCap($view, $rate)) {
                return null;
            }

            if (! $this->withinDailyBudget($campaign)) {
                return null;
            }

            $charge = $campaign->charge();
            $spent = $campaign->spent_kobo + $charge->kobo;

            $campaign->spent_kobo = $spent;

            // Say so the moment it becomes true, so the feed can stop offering
            // a story that can no longer pay the next person who watches it.
            if ($spent + $charge->kobo > $campaign->budget_kobo) {
                $campaign->status = StoryCampaign::EXHAUSTED;
            }

            $campaign->save();

            return StoryViewReward::create([
                'user_id' => $view->user_id,
                'campaign_id' => $campaign->id,
                'story_view_id' => $view->id,

                // From the campaign, not from the current rate: this is what
                // the merchant funded at.
                'amount_kobo' => $campaign->reward_kobo,
                'platform_fee_kobo' => $campaign->platform_fee_kobo,

                'status' => RewardStatus::Pending,
                'clears_at' => now()->addDays($rate->clearance_days),
            ]);
        });
    }

    /**
     * Whether this viewer has already earned as much from views as a day allows.
     *
     * Counts what has been opened today whatever became of it — a forfeited
     * reward still used up the day's allowance, or the cap would be a
     * suggestion to anybody willing to churn.
     */
    private function overDailyCap(StoryView $view, ViewRate $rate): bool
    {
        if ($rate->daily_reward_cap_kobo <= 0) {
            return false;
        }

        $earnedToday = (int) StoryViewReward::where('user_id', $view->user_id)
            ->where('created_at', '>=', now()->startOfDay())
            ->sum('amount_kobo');

        return $earnedToday + $rate->reward_kobo > $rate->daily_reward_cap_kobo;
    }

    /** Whether today's pacing limit leaves room for one more view. */
    private function withinDailyBudget(StoryCampaign $campaign): bool
    {
        if ($campaign->daily_budget_kobo === null) {
            return true;
        }

        $spentToday = (int) $campaign->viewRewards()
            ->where('created_at', '>=', now()->startOfDay())
            ->sum(DB::raw('amount_kobo + platform_fee_kobo'));

        return $spentToday + $campaign->charge()->kobo <= $campaign->daily_budget_kobo;
    }
}
