<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;
use Illuminate\Support\Facades\DB;

/**
 * Bunny finished encoding: start the clock.
 *
 * `expires_at` is set HERE, not when the upload began. A merchant whose video
 * took four minutes to encode would otherwise lose four minutes of a one-hour
 * story they paid for.
 *
 * The story still is not visible — moderation has to pass first.
 */
final class PublishStory
{
    public function __invoke(Story $story): bool
    {
        return (bool) DB::transaction(function () use ($story) {
            $fresh = Story::whereKey($story->id)->lockForUpdate()->first();

            if ($fresh === null || $fresh->status !== Story::UPLOADING
                && $fresh->status !== Story::PROCESSING) {
                return false;
            }

            $lifetime = Story::lifetimeFor($fresh->plan_tier);

            $fresh->forceFill([
                'status' => Story::READY,
                'published_at' => now(),
                'expires_at' => now()->addSeconds($lifetime),
            ])->save();

            return true;
        });
    }
}
