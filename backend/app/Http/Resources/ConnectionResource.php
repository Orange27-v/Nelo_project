<?php

declare(strict_types=1);

namespace App\Http\Resources;

use App\Models\Connection;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * An established connection, for whichever side is asking.
 *
 * This is the ONE place a phone number is returned, and only to a party to
 * the connection — the app needs it to write the contact on the device. The
 * disclosure was recorded when the sync was accepted.
 */
final class ConnectionResource extends JsonResource
{
    public function __construct($resource, private readonly string $side)
    {
        parent::__construct($resource);
    }

    public function toArray(Request $request): array
    {
        /** @var Connection $connection */
        $connection = $this->resource;

        $counterparty = $this->side === 'customer'
            ? [
                'kind' => 'business',
                'id' => $connection->business->id,
                'name' => $connection->business->name,
                'category' => $connection->business->category,
                'is_verified' => $connection->business->isVerified(),
                'phone' => $connection->business->phone ?? $connection->business->user->phone,
            ]
            : [
                'kind' => 'customer',
                'id' => $connection->user->id,
                'name' => $connection->user->name,
                'city' => $connection->user->lga,
                'phone' => $connection->user->phone,
            ];

        return [
            'id' => $connection->id,
            'status' => $connection->status,
            'synced_at' => $connection->synced_at->toIso8601String(),
            'broken_at' => $connection->broken_at?->toIso8601String(),
            'break_reason' => $connection->break_reason?->value,
            'counterparty' => $counterparty,
            'reward' => $this->whenLoaded('reward', fn () => $connection->reward === null ? null : [
                'status' => $connection->reward->status->value,
                'amount_kobo' => $connection->reward->amount_kobo,
                'clears_at' => $connection->reward->clears_at->toIso8601String(),
                'days_remaining' => $connection->reward->daysRemaining(),
            ]),
        ];
    }
}
