<?php

declare(strict_types=1);

namespace App\Http\Resources;

use App\Models\Business;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * A business as a customer sees it in Discover.
 *
 * Symmetrical with LeadResource: the merchant's phone is not here either
 * until the sync is mutual. The asymmetry people expect — that a business is
 * public and a customer is private — is not one this product makes, because
 * the number is what is being traded in both directions.
 */
final class BusinessCardResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        /** @var Business $business */
        $business = $this->resource;

        return [
            'id' => $business->id,
            'name' => $business->name,
            'category' => $business->category,
            'tagline' => $business->tagline,
            'description' => $business->description,
            'city' => $business->lga,
            'state' => $business->state,
            'is_verified' => $business->isVerified(),
            'verification_tier' => $business->verification_tier,
            'categories' => $this->whenLoaded('targetInterests',
                fn () => $business->targetInterests->pluck('name')),
        ];
    }
}
