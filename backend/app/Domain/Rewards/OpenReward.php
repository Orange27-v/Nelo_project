<?php

declare(strict_types=1);

namespace App\Domain\Rewards;

use App\Domain\Ledger\InsufficientFunds;
use App\Domain\Ledger\PlaceHold;
use App\Domain\Ledger\Wallet;
use App\Models\Business;
use App\Models\Connection;
use App\Models\PlatformRate;
use App\Models\Reward;
use App\Notifications\Events\WalletLow;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

/**
 * A sync confirmed: open the window, reserve the money, credit nobody.
 *
 * R1 is the rule the whole position rests on — **a confirmed sync credits
 * nothing**. The moment saving a contact produces money, the product is
 * buying contacts. So this creates a pending reward and places a hold on the
 * merchant's wallet, and that is all. Nothing reaches the customer's balance
 * until the connection has survived the window.
 *
 * The reward and its hold are written in ONE transaction. Splitting them
 * leaves an unfunded reward behind when the merchant's wallet cannot cover
 * the price: it would sit pending, mature five days later, be marked cleared,
 * and only then fail at capture — leaving a customer looking at a reward
 * marked paid that no money ever backed.
 *
 * The price is copied onto the reward rather than read from config at
 * clearance, so changing what a sync costs never revalues one already earned.
 */
final class OpenReward
{
    /**
     * How few syncs left counts as "running out".
     *
     * Enough warning to top up before it bites, and not so many that the
     * notification arrives while the merchant is still comfortable.
     */
    private const LOW_BALANCE_SYNCS = 3;

    public function __construct(private readonly PlaceHold $placeHold) {}

    /**
     * @return Reward|null the new reward, or null when this business has
     *                     already rewarded this customer (R5)
     *
     * @throws InsufficientFunds when the merchant cannot cover it
     */
    public function __invoke(Connection $connection): ?Reward
    {
        /*
         * Read once, here, and snapshotted onto the reward below. An
         * administrator moving the price mid-transaction must not price one
         * half of this reward differently from the other.
         */
        $rates = PlatformRate::current();

        $rewardAmount = $rates->reward();
        $syncPrice = $rates->syncPrice();

        try {
            $opened = DB::transaction(function () use ($connection, $rewardAmount, $syncPrice, $rates) {
                $reward = Reward::create([
                    'connection_id' => $connection->id,
                    'user_id' => $connection->user_id,
                    'business_id' => $connection->business_id,
                    'amount_kobo' => $rewardAmount->kobo,
                    'sync_price_kobo' => $syncPrice->kobo,
                    'status' => RewardStatus::Pending,
                    'synced_at' => $connection->synced_at,
                    'clears_at' => $connection->synced_at->copy()
                        ->addDays($rates->clearance_days),
                ]);

                // Throws InsufficientFunds, which rolls the reward back with
                // it. A merchant who cannot pay does not get the connection.
                $hold = ($this->placeHold)(
                    business: $connection->business,
                    amount: $syncPrice,
                    idempotencyKey: "reward:{$reward->id}:hold",
                    reference: $reward,
                );

                $reward->forceFill(['hold_transaction_id' => $hold->id])->save();

                return $reward;
            });

            $this->warnIfRunningOut($connection->business);

            return $opened;
        } catch (QueryException $e) {
            /*
             * R5 — one reward per business, ever.
             *
             * The unique index on (user_id, business_id) is the enforcement;
             * this catches the violation rather than checking first, because
             * a check followed by an insert is two statements a concurrent
             * request can slip between. Sync → unsync → re-sync must not farm
             * the same business twice, and that includes doing it from two
             * devices at once.
             */
            if ($this->isDuplicate($e)) {
                return null;
            }

            throw $e;
        }
    }

    private function isDuplicate(QueryException $e): bool
    {
        // 23000 is the SQL standard integrity-constraint class; MySQL and
        // SQLite both report a unique violation under it.
        return $e->getCode() === '23000';
    }

    /**
     * Tell a merchant before they run out, not after.
     *
     * Checked here because this is the only place money leaves a business
     * wallet, so it is the only place the balance can newly cross the line.
     *
     * The threshold is a handful of syncs rather than zero: a merchant told
     * they have run out has already stopped reaching people, and the point of
     * the notification is to prevent that rather than to report it.
     */
    private function warnIfRunningOut(Business $business): void
    {
        $price = PlatformRate::current()->syncPrice();

        if ($price->isZero()) {
            return;
        }

        $available = app(Wallet::class)->forBusiness($business)->fresh()->balance();
        $left = intdiv($available->kobo, $price->kobo);

        if ($left > self::LOW_BALANCE_SYNCS) {
            return;
        }

        $business->loadMissing('user');

        $business->user->notify(new WalletLow($available, $left));
    }
}
