<?php

declare(strict_types=1);

namespace App\Domain\Rewards;

use App\Domain\Ledger\ReleaseHold;
use App\Models\Connection;
use App\Models\Reward;
use App\Notifications\Events\RewardForfeited;
use Illuminate\Support\Facades\DB;

/**
 * A connection ended. Decide what happens to the money.
 *
 * Three rules meet here:
 *
 *  - **R2.** A break the customer caused forfeits the pending reward. Not
 *    postponed — forfeited. Without a forfeit path the clearance window is
 *    just a five-day delay, and the reward is a piece rate again.
 *  - **R3.** A business dropping the customer does not forfeit. The reward
 *    stays pending and still clears on its original date.
 *  - **R4.** An already-cleared reward is untouched, whatever the reason.
 *    There is no retroactive debit, ever.
 */
final class BreakConnection
{
    public function __construct(private readonly ReleaseHold $release) {}

    public function __invoke(Connection $connection, ConnectionBreak $reason): Connection
    {
        $forfeited = DB::transaction(function () use ($connection, $reason) {
            $fresh = Connection::whereKey($connection->id)->lockForUpdate()->first();

            if ($fresh === null || ! $fresh->isActive()) {
                return null;
            }

            $fresh->forceFill([
                'status' => Connection::BROKEN,
                'broken_at' => now(),
                'break_reason' => $reason,
            ])->save();

            if (! $reason->forfeitsReward()) {
                return null;
            }

            $reward = Reward::where('connection_id', $fresh->id)
                ->where('status', RewardStatus::Pending)
                ->lockForUpdate()
                ->first();

            // Nothing pending means either no reward was ever opened, or it
            // already cleared. Both are correct outcomes and neither is an
            // error — R4 is what makes the second one safe.
            if ($reward === null) {
                return null;
            }

            $reward->forceFill([
                'status' => RewardStatus::Forfeited,
                'forfeited_at' => now(),
                'forfeit_reason' => $reason,
            ])->save();

            return $reward;
        });

        if ($forfeited !== null) {
            // The whole reserved amount goes back to the merchant, platform
            // share included: Nelo takes nothing from a connection that did
            // not hold. Handbook section 4.10.
            $transaction = ($this->release)(
                business: $forfeited->business,
                amount: $forfeited->syncPrice(),
                idempotencyKey: "reward:{$forfeited->id}:release",
                reference: $forfeited,
            );

            $forfeited->forceFill(['settlement_transaction_id' => $transaction->id])->save();

            // Not pushed — see RewardForfeited. This is almost always the
            // direct result of something the customer just did, and it goes
            // to the inbox so it can be found rather than interrupting them
            // to say their own action had its stated consequence.
            $forfeited->user->notify(new RewardForfeited(
                businessName: $forfeited->business->name,
                amount: $forfeited->amount(),
            ));
        }

        return $connection->fresh();
    }
}
