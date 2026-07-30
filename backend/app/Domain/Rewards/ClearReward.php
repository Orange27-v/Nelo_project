<?php

declare(strict_types=1);

namespace App\Domain\Rewards;

use App\Domain\Ledger\CaptureHold;
use App\Models\Reward;
use App\Notifications\Events\RewardCleared;
use Illuminate\Support\Facades\DB;

/**
 * The window closed with the connection standing: pay it.
 *
 * The held ₦36 splits into ₦25 for the customer and ₦11 for the platform, and
 * the reward becomes terminal. After this, R4 applies: the money is the
 * customer's even if they unsync the next day. There is no action anywhere in
 * this codebase that takes it back.
 *
 * Deliberately does NOT require the connection to still be active. R3: a
 * business dropping the customer breaks the connection but must not stop the
 * reward clearing.
 */
final class ClearReward
{
    public function __construct(private readonly CaptureHold $capture) {}

    /**
     * @return bool true if this call cleared it, false if there was nothing
     *              to do — already terminal, or not yet due
     */
    public function __invoke(Reward $reward): bool
    {
        $cleared = DB::transaction(function () use ($reward) {
            // Re-read under a lock. Two sweeps overlapping, or a sweep racing
            // a forfeit, must not both decide they are the one acting.
            $fresh = Reward::whereKey($reward->id)->lockForUpdate()->first();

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

        // After the status commits, so a crash here leaves a reward marked
        // cleared with no payment — visible and repairable — rather than a
        // payment with no record of why it happened. CaptureHold is
        // idempotent on this key, so the retry completes it.
        $transaction = ($this->capture)(
            business: $cleared->business,
            user: $cleared->user,
            reward: $cleared->amount(),
            platformFee: $cleared->platformFee(),
            idempotencyKey: "reward:{$cleared->id}:capture",
            reference: $cleared,
        );

        $cleared->forceFill(['settlement_transaction_id' => $transaction->id])->save();

        // After the money has actually moved. A notification sent before the
        // capture could tell somebody their reward cleared and then have the
        // capture fail, which is the one direction of error that costs trust.
        $cleared->user->notify(new RewardCleared(
            businessName: $cleared->business->name,
            amount: $cleared->amount(),
        ));

        return true;
    }
}
