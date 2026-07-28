<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Business;

use App\Domain\Rewards\BreakConnection;
use App\Domain\Rewards\ConnectionBreak;
use App\Domain\Sync\AcceptSync;
use App\Domain\Sync\DeclineSync;
use App\Domain\Sync\FlagConnection;
use App\Domain\Sync\SyncException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Sync\FlagConnectionRequest;
use App\Http\Resources\ConnectionResource;
use App\Http\Resources\SyncRequestResource;
use App\Models\Connection;
use App\Models\SyncRequest;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class SyncController extends Controller
{
    /** Sent and received, matching the tabs on the merchant dashboard. */
    public function requests(Request $request): JsonResponse
    {
        $requests = SyncRequest::where('business_id', $request->user()->business->id)
            ->when($request->filled('direction'), fn ($q) => $q->where(
                'initiator',
                $request->string('direction')->toString() === 'sent'
                    ? SyncRequest::FROM_BUSINESS
                    : SyncRequest::FROM_CUSTOMER,
            ))
            ->pending()
            ->with(['user.interests'])
            ->latest('requested_at')
            ->paginate(20);

        return SyncRequestResource::collection(
            $requests->through(fn ($r) => new SyncRequestResource($r, 'business'))
        )->response();
    }

    public function connections(Request $request): JsonResponse
    {
        $connections = Connection::where('business_id', $request->user()->business->id)
            ->with(['user', 'reward'])
            ->latest('synced_at')
            ->paginate(20);

        return ConnectionResource::collection(
            $connections->through(fn ($c) => new ConnectionResource($c, 'business'))
        )->response();
    }

    /** A customer asked first; the merchant answers. */
    public function accept(Request $request, SyncRequest $syncRequest, AcceptSync $accept): JsonResponse
    {
        $this->assertOwn($request, $syncRequest);

        $connection = $accept($syncRequest);

        return response()->json(
            new ConnectionResource($connection->load(['user', 'reward']), 'business')
        );
    }

    public function decline(Request $request, SyncRequest $syncRequest, DeclineSync $decline): JsonResponse
    {
        $this->assertOwn($request, $syncRequest);

        $decline($syncRequest);

        return response()->json(status: 204);
    }

    /**
     * The merchant dropping a customer.
     *
     * R3: this does NOT forfeit the customer's pending reward. The connection
     * breaks and the reward still clears on its original date — otherwise a
     * business could take the connection, drop it on day four, and keep its
     * money.
     */
    public function remove(Request $request, Connection $connection, BreakConnection $break): JsonResponse
    {
        $this->assertOwnConnection($request, $connection);

        $break($connection, ConnectionBreak::BusinessRemoved);

        return response()->json(
            new ConnectionResource($connection->fresh(['user', 'reward']), 'business')
        );
    }

    public function flag(
        FlagConnectionRequest $request,
        Connection $connection,
        FlagConnection $flag,
    ): JsonResponse {
        $this->assertOwnConnection($request, $connection);

        $flag(
            connection: $connection,
            reporter: $request->user(),
            side: 'business',
            reason: $request->string('reason')->toString(),
            detail: $request->string('detail')->toString() ?: null,
        );

        return response()->json(status: 202);
    }

    private function assertOwn(Request $request, SyncRequest $syncRequest): void
    {
        if ($syncRequest->business_id !== $request->user()->business->id) {
            throw SyncException::notYours();
        }
    }

    private function assertOwnConnection(Request $request, Connection $connection): void
    {
        if ($connection->business_id !== $request->user()->business->id) {
            throw SyncException::notYours();
        }
    }
}
