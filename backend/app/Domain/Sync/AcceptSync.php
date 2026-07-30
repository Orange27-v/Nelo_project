<?php

declare(strict_types=1);

namespace App\Domain\Sync;

use App\Domain\Ledger\InsufficientFunds;
use App\Domain\Rewards\OpenReward;
use App\Models\Connection;
use App\Models\SyncRequest;
use App\Notifications\Events\SyncAccepted;
use App\Notifications\NeloNotification;
use Illuminate\Support\Facades\DB;

/**
 * Both sides have now said yes. This is the moment everything happens.
 *
 * Three things, in one transaction:
 *
 *  1. The connection opens.
 *  2. The reward opens and the merchant's ₦36 is reserved — if this request
 *     earns one. R1 still holds: nothing is credited to anybody.
 *  3. The phone numbers are disclosed, each side to the other, and both
 *     disclosures are recorded.
 *
 * One transaction because a merchant charged for a connection that failed to
 * open, or a number released for a connection that never existed, are both
 * worse than the whole thing failing and being retried.
 */
final class AcceptSync
{
    public function __construct(
        private readonly OpenReward $openReward,
        private readonly DiscloseContact $disclose,
    ) {}

    /**
     * @throws SyncException when the request is not answerable
     * @throws InsufficientFunds when the merchant cannot cover it
     */
    public function __invoke(SyncRequest $request): Connection
    {
        [$connection, $initiator] = DB::transaction(function () use ($request) {
            $fresh = SyncRequest::whereKey($request->id)->lockForUpdate()->first();

            if ($fresh === null || ! $fresh->isPending()) {
                throw SyncException::notPending();
            }

            $fresh->forceFill([
                'status' => SyncRequest::ACCEPTED,
                'responded_at' => now(),
            ])->save();

            $connection = Connection::updateOrCreate(
                [
                    'business_id' => $fresh->business_id,
                    'user_id' => $fresh->user_id,
                ],
                [
                    'status' => Connection::ACTIVE,
                    'synced_at' => now(),
                    'broken_at' => null,
                    'break_reason' => null,
                ],
            );

            /*
             * R5 does the work here. Re-syncing after an unsync reactivates
             * this same connection row, and OpenReward returns null because
             * the customer has already been rewarded by this business once.
             * The merchant is not charged again either — no reward, no hold.
             */
            if ($fresh->opens_reward) {
                ($this->openReward)($connection);
            }

            // Only now, and never before: acceptance is the consent.
            ($this->disclose)->forConnection($connection->load(['user', 'business']));

            return [$connection, $fresh->initiator];
        });

        $this->tellTheOtherSide($connection, $initiator);

        return $connection;
    }

    /**
     * Tell whoever was waiting.
     *
     * Sent after the transaction commits, not inside it: a notification queued
     * within a transaction that then rolls back would announce a sync that
     * never happened, and there is no way to take that back.
     *
     * Only the party who did NOT accept is told. The one who tapped accept is
     * looking at the result already.
     */
    private function tellTheOtherSide(Connection $connection, string $initiator): void
    {
        $connection->loadMissing(['user', 'business.user']);

        // A business-initiated request is accepted by the customer, so the
        // merchant is the one who has been waiting — and who has just been
        // charged.
        if ($initiator === SyncRequest::FROM_BUSINESS) {
            $connection->business->user->notify(new SyncAccepted(
                counterpartyName: (string) $connection->user->name,
                connectionId: $connection->id,
                side: NeloNotification::BUSINESS,
            ));

            return;
        }

        $connection->user->notify(new SyncAccepted(
            counterpartyName: $connection->business->name,
            connectionId: $connection->id,
            side: NeloNotification::CUSTOMER,
        ));
    }
}
