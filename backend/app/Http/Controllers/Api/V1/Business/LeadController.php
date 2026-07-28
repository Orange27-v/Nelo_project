<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Business;

use App\Domain\Discovery\BusinessLeadSearch;
use App\Domain\Sync\RequestSync;
use App\Domain\Sync\SyncException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Sync\BulkSyncRequest;
use App\Http\Requests\Sync\SearchLeadsRequest;
use App\Http\Resources\LeadResource;
use App\Models\SyncRequest;
use App\Models\User;
use Illuminate\Http\JsonResponse;

final class LeadController extends Controller
{
    /** Customers this business may ask. Never returns a phone number. */
    public function index(SearchLeadsRequest $request, BusinessLeadSearch $search): JsonResponse
    {
        $leads = $search(
            business: $request->user()->business,
            filters: $request->validated(),
            perPage: (int) $request->integer('per_page', 20),
        );

        return LeadResource::collection($leads)->response();
    }

    /**
     * Ask one or several customers at once.
     *
     * Bulk is per-customer rather than all-or-nothing: one lead who has since
     * paused their earnings should not sink a batch of fifty. The response
     * says exactly which ones did not go through and why, so the merchant is
     * not left guessing at a count.
     */
    public function store(BulkSyncRequest $request, RequestSync $requestSync): JsonResponse
    {
        $business = $request->user()->business;

        $sent = [];
        $skipped = [];

        foreach (User::whereIn('id', $request->array('user_ids'))->get() as $user) {
            try {
                $syncRequest = $requestSync(
                    business: $business,
                    user: $user,
                    initiator: SyncRequest::FROM_BUSINESS,
                    // R7: the customer earns, the business pays. Stated at
                    // the call site because there is no safe default.
                    opensReward: true,
                );

                $sent[] = $syncRequest->id;
            } catch (SyncException $e) {
                $skipped[] = ['user_id' => $user->id, 'reason' => $e->errorCode];
            }
        }

        return response()->json([
            'sent' => count($sent),
            'skipped' => $skipped,
            'request_ids' => $sent,
        ], $sent === [] ? 422 : 201);
    }
}
