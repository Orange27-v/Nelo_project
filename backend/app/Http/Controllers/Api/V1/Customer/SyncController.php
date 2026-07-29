<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Rewards\BreakConnection;
use App\Domain\Rewards\ConnectionBreak;
use App\Domain\Rewards\RewardStatus;
use App\Domain\Sync\AcceptSync;
use App\Domain\Sync\DeclineSync;
use App\Domain\Sync\FlagConnection;
use App\Domain\Sync\RequestSync;
use App\Domain\Sync\SyncException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Sync\FlagConnectionRequest;
use App\Http\Requests\Sync\StartSyncRequest;
use App\Http\Resources\ConnectionResource;
use App\Http\Resources\SyncRequestResource;
use App\Models\Business;
use App\Models\Connection;
use App\Models\Reward;
use App\Models\Story;
use App\Models\SyncRequest;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class SyncController extends Controller
{
    /** Requests waiting on the customer, and requests they have sent. */
    public function requests(Request $request): JsonResponse
    {
        $requests = SyncRequest::where('user_id', $request->user()->id)
            ->pending()
            ->with(['business.targetInterests'])
            ->latest('requested_at')
            ->paginate(20);

        return SyncRequestResource::collection(
            $requests->through(fn ($r) => new SyncRequestResource($r, 'customer'))
        )->response();
    }

    /** Everything the customer is synced with. */
    public function connections(Request $request): JsonResponse
    {
        $connections = Connection::where('user_id', $request->user()->id)
            ->with(['business.user', 'reward'])
            ->latest('synced_at')
            ->paginate(20);

        return ConnectionResource::collection(
            $connections->through(fn ($c) => new ConnectionResource($c, 'customer'))
        )->response();
    }

    /**
     * The customer reaching out first, from Discover or a story.
     *
     * No consent check on the category: they chose this business themselves,
     * which is consent enough on its own.
     */
    public function store(StartSyncRequest $request, RequestSync $requestSync): JsonResponse
    {
        $business = Business::findOrFail($request->integer('business_id'));

        // Attribution, when the customer came from a story. Scoped to this
        // business so a story id from somewhere else credits nobody.
        $story = $request->filled('story_id')
            ? Story::where('business_id', $business->id)
                ->whereKey($request->integer('story_id'))
                ->first()
            : null;

        $syncRequest = $requestSync(
            business: $business,
            user: $request->user(),
            initiator: SyncRequest::FROM_CUSTOMER,
            // R7 again: the customer is the earning side either way.
            opensReward: true,
            source: $story,
        );

        return response()->json(new SyncRequestResource($syncRequest->load('business'), 'customer'), 201);
    }

    /**
     * Accept — the moment the connection opens, the money is reserved and the
     * numbers are exchanged.
     */
    public function accept(Request $request, SyncRequest $syncRequest, AcceptSync $accept): JsonResponse
    {
        $this->assertOwn($request, $syncRequest);

        $connection = $accept($syncRequest);

        return response()->json(
            new ConnectionResource($connection->load(['business.user', 'reward']), 'customer')
        );
    }

    public function decline(Request $request, SyncRequest $syncRequest, DeclineSync $decline): JsonResponse
    {
        $this->assertOwn($request, $syncRequest);

        $decline($syncRequest);

        return response()->json(status: 204);
    }

    /**
     * Unsync.
     *
     * R6 — the cost is stated before the tap, not after. The app shows the
     * amount being given up in its confirmation, and `preview` below is where
     * that number comes from, so the two cannot disagree.
     */
    public function unsync(Request $request, Connection $connection, BreakConnection $break): JsonResponse
    {
        $this->assertOwnConnection($request, $connection);

        $break($connection, ConnectionBreak::CustomerUnsynced);

        return response()->json(
            new ConnectionResource($connection->fresh(['business.user', 'reward']), 'customer')
        );
    }

    /** What unsyncing would cost, so the confirmation can say it out loud. */
    public function unsyncPreview(Request $request, Connection $connection): JsonResponse
    {
        $this->assertOwnConnection($request, $connection);

        $reward = Reward::where('connection_id', $connection->id)
            ->where('status', RewardStatus::Pending)
            ->first();

        return response()->json([
            'forfeits_reward' => $reward !== null,
            'amount_kobo' => $reward->amount_kobo ?? 0,
            'days_remaining' => $reward?->daysRemaining() ?? 0,
        ]);
    }

    public function flag(
        FlagConnectionRequest $request,
        Connection $connection,
        FlagConnection $flag,
    ): JsonResponse {
        $this->assertOwnConnection($request, $connection);

        // Reporting does not break the connection or forfeit the reward — an
        // administrator decides. Otherwise "flag them" becomes a way to claw
        // money back.
        $flag(
            connection: $connection,
            reporter: $request->user(),
            side: 'customer',
            reason: $request->string('reason')->toString(),
            detail: $request->string('detail')->toString() ?: null,
        );

        return response()->json(status: 202);
    }

    private function assertOwn(Request $request, SyncRequest $syncRequest): void
    {
        if ($syncRequest->user_id !== $request->user()->id) {
            throw SyncException::notYours();
        }
    }

    private function assertOwnConnection(Request $request, Connection $connection): void
    {
        if ($connection->user_id !== $request->user()->id) {
            throw SyncException::notYours();
        }
    }
}
