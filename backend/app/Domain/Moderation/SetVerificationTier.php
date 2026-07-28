<?php

declare(strict_types=1);

namespace App\Domain\Moderation;

use App\Models\Admin;
use App\Models\Business;

/**
 * Grant or revoke a verification badge.
 *
 * Admin-only, never self-service: verification raises visibility in Discover
 * and in the story feed, so it is a commercial lever. A merchant who could
 * set their own tier would rank themselves to the top for free.
 */
final class SetVerificationTier
{
    public function __invoke(Business $business, string $tier, Admin $admin): Business
    {
        $business->forceFill([
            'verification_tier' => $tier,
            'verified_at' => $tier === Business::TIER_NONE ? null : now(),
        ])->save();

        activity()->causedBy($admin)->performedOn($business)
            ->withProperties(['tier' => $tier])->log('business.verification_set');

        return $business->fresh();
    }
}
