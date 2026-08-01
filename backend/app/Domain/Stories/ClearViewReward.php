<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Domain\Ledger\CaptureHold;
use App\Domain\Rewards\RewardStatus;
use App\Models\StoryViewReward;
use Illuminate\Support\Facades\DB;

/**
 * The review window closed: pay the viewer.
 *
 * The money has been sitting in the merchant's held account since the campaign
 * was funded. This is the moment a slice of it becomes the viewer's and the
 * platform's, in one balanced movement.
 *
 * Same ordering as the sync reward, for the same reason: the status commits
 * first, so a crash before the capture leaves a reward marked cleared with no
 * payment — visible and repairable — rather than a payment with nothing
 * recording why it happened. The capture is idempotent on its key, so the retry
 * finishes the job.
 */
final class ClearViewReward
{
    public function __construct(private readonly CaptureHold $capture) {}

    /**
     * @return bool true if this call cleared it, false if there was nothing to
     *              do — already terminal, or not yet due
     */
    public function __invoke(StoryViewReward $reward): bool
    {
        $cleared = DB::transaction(function () use ($reward) {
            // Two sweeps overlapping must not both decide they are the one
            // acting.
            $fresh = StoryViewReward::whereKey($reward->id)->lockForUpdate()->first();

            if ($fresh === null || ! $fresh->hasMatured()) {
                return null;
            }

            $fresh->forceFill([
                'status' => RewardStatus::Cleared,
                'cleared_at' => now(),
            ])->save();

            return $fresh;
        });

        if ($cleared === null) {
            return false;
        }

        $cleared->loadMissing('campaign.business', 'user');

        ($this->capture)(
            business: $cleared->campaign->business,
            user: $cleared->user,
            reward: $cleared->amount(),
            platformFee: $cleared->platformFee(),
            idempotencyKey: "storyview:{$cleared->id}:capture",
            reference: $cleared,
        );

        /*
         * No notification. A sync reward clearing is worth telling somebody
         * about; ₦1 for a story view, several times a day, would be a stream of
         * notifications nobody wants and everybody turns off — taking the sync
         * ones with them.
         */

        return true;
    }
}
