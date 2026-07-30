<?php

declare(strict_types=1);

namespace App\Domain\Sync;

use App\Models\Business;
use App\Models\Connection;
use App\Models\SyncRequest;
use App\Models\User;
use App\Notifications\Events\SyncRequested;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

/**
 * Ask to connect. Nothing is charged and no number moves.
 *
 * A merchant may only ask a customer who has opted into their category —
 * `user_interests_screen.dart:51`, and doc.md line 31. That is not a search
 * filter that could be relaxed later for reach; it is the consent boundary,
 * so it is checked here as well as in the search that produced the lead.
 */
final class RequestSync
{
    /**
     * @param  bool  $opensReward  R7 — no default, deliberately. Both sides
     *                             share this flow, and either default would
     *                             eventually pay the wrong party silently.
     */
    public function __invoke(
        Business $business,
        User $user,
        string $initiator,
        bool $opensReward,
        ?Model $source = null,
    ): SyncRequest {
        $this->assertAllowed($business, $user, $initiator);

        try {
            $created = DB::transaction(fn () => SyncRequest::create([
                'business_id' => $business->id,
                'user_id' => $user->id,
                'initiator' => $initiator,
                'opens_reward' => $opensReward,
                'status' => SyncRequest::PENDING,
                'requested_at' => now(),
                'expires_at' => now()->addDays(14),
                'source_type' => $source?->getMorphClass(),
                'source_id' => $source?->getKey(),
            ]));

            // Only a merchant reaching out is worth telling somebody about.
            // A customer asking a business is already visible to that business
            // on their own Syncs screen, and after the commit either way — a
            // notification inside a transaction that rolls back would announce
            // a request that does not exist.
            if ($initiator === SyncRequest::FROM_BUSINESS) {
                $user->notify(new SyncRequested($business, $created->id));
            }

            return $created;
        } catch (QueryException $e) {
            if ($e->getCode() !== '23000') {
                throw $e;
            }

            // One open ask per pair. A merchant asking twice finds the first
            // request rather than filling the customer's screen with cards.
            $existing = SyncRequest::where('business_id', $business->id)
                ->where('user_id', $user->id)
                ->first();

            if ($existing?->isPending()) {
                return $existing;
            }

            throw SyncException::alreadyAnswered();
        }
    }

    private function assertAllowed(Business $business, User $user, string $initiator): void
    {
        if ($business->isSuspended()) {
            throw SyncException::businessSuspended();
        }

        if (Connection::where('business_id', $business->id)
            ->where('user_id', $user->id)
            ->exists()
        ) {
            throw SyncException::alreadyConnected();
        }

        // A merchant reaching out has to clear the consent boundary. A
        // customer reaching out has already chosen this business themselves,
        // which is consent enough on its own.
        if ($initiator === SyncRequest::FROM_BUSINESS) {
            if (! $user->isReachable()) {
                throw SyncException::notReachable();
            }

            if (! $this->sharesAnInterest($business, $user)) {
                throw SyncException::outsideChosenCategories();
            }
        }
    }

    /**
     * Does this business target a category the customer chose?
     *
     * A business with no audience set reaches nobody, which is the honest
     * default: it has not said who it wants, so it does not get everyone.
     */
    private function sharesAnInterest(Business $business, User $user): bool
    {
        return $business->targetInterests()
            ->whereIn('interests.id', $user->interests()->pluck('interests.id'))
            ->exists();
    }
}
