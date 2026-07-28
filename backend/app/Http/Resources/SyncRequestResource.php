<?php

declare(strict_types=1);

namespace App\Http\Resources;

use App\Models\SyncRequest;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * An unanswered ask. No phone number: it has not been accepted yet, which is
 * the whole point of it being a request.
 */
final class SyncRequestResource extends JsonResource
{
    public function __construct($resource, private readonly string $side)
    {
        parent::__construct($resource);
    }

    public function toArray(Request $request): array
    {
        /** @var SyncRequest $syncRequest */
        $syncRequest = $this->resource;

        return [
            'id' => $syncRequest->id,
            'status' => $syncRequest->status,
            'initiator' => $syncRequest->initiator,
            'awaiting_you' => $this->side === 'customer'
                ? $syncRequest->awaitsCustomer()
                : ! $syncRequest->awaitsCustomer(),
            'requested_at' => $syncRequest->requested_at->toIso8601String(),
            'expires_at' => $syncRequest->expires_at?->toIso8601String(),
            'reward_kobo' => $syncRequest->opens_reward
                ? (int) config('nelo.reward_kobo')
                : null,
            'counterparty' => $this->side === 'customer'
                ? new BusinessCardResource($syncRequest->business)
                : new LeadResource($syncRequest->user),
        ];
    }
}
