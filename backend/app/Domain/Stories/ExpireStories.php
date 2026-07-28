<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;

/**
 * Retires stories whose window has closed.
 *
 * Belt and braces rather than the actual control: the feed already filters on
 * `expires_at`, and a signed URL already cannot outlive the story. This makes
 * the state visible — a merchant looking at their own posts should see
 * "ended", not a story that quietly stopped appearing.
 */
final class ExpireStories
{
    /** @return int how many were retired */
    public function __invoke(): int
    {
        return Story::where('status', Story::READY)
            ->where('expires_at', '<=', now())
            ->update(['status' => Story::EXPIRED]);
    }
}
