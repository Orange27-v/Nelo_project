<?php

declare(strict_types=1);

namespace App\Http\Resources;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * A customer as a merchant may see them, before any connection exists.
 *
 * There is no phone number here and there must never be one. If a future
 * change needs the merchant to have it, that change goes through
 * DiscloseContact at acceptance — not through this class.
 *
 * Written as an explicit whitelist rather than `$user->toArray()` minus a few
 * keys, so a column added to `users` later cannot appear here by accident.
 */
final class LeadResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        /** @var User $lead */
        $lead = $this->resource;

        return [
            'id' => $lead->id,
            'name' => $lead->name,
            // City only. The exact address is nobody's business, and the LGA
            // is what targeting actually uses.
            'city' => $lead->lga,
            'state' => $lead->state,
            'interests' => $lead->interests->pluck('name'),
            'last_active_at' => $lead->last_active_at?->toIso8601String(),
            'member_since' => $lead->created_at?->toDateString(),
        ];
    }
}
