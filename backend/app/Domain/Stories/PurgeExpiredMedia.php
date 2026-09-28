<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;
use App\Services\Media\BunnyStream;
use App\Services\Media\CloudflareStream;
use App\Services\Media\MediaException;
use Illuminate\Support\Facades\Log;

/**
 * Delete the media of stories that ended long ago.
 *
 * `purge_after_days` has been config since stories were added and nothing ever
 * read it: `purged_at` was written nowhere and `delete()` had no
 * call sites, so every video ever uploaded is still being billed for.
 *
 * The row survives; only the media goes. What was posted has to remain
 * answerable after the file is gone.
 */
final class PurgeExpiredMedia
{
    public function __construct(
        private readonly CloudflareStream $cloudflare,
        private readonly BunnyStream $bunny,
    ) {}

    /** @return int how many had their media removed */
    public function __invoke(): int
    {
        $cutoff = now()->subDays((int) config('nelo.stories.purge_after_days'));
        $purged = 0;

        Story::query()
            ->whereNull('purged_at')
            ->whereNotNull('bunny_video_id')
            ->where('expires_at', '<=', $cutoff)
            ->orderBy('id')
            ->chunkById(100, function ($stories) use (&$purged) {
                foreach ($stories as $story) {
                    if ($this->purge($story)) {
                        $purged++;
                    }
                }
            });

        return $purged;
    }

    private function purge(Story $story): bool
    {
        $useCloudflare = (string) config('services.cloudflare.stream.account_id') !== '';

        try {
            if ($useCloudflare) {
                $this->cloudflare->delete($story->bunny_video_id);
            } else {
                $this->bunny->delete($story->bunny_video_id);
            }
        } catch (MediaException $e) {
            // Left unmarked so the next sweep tries again. Bunny being
            // unreachable is a reason to wait, not a reason to forget.
            Log::warning('Could not purge story media', [
                'story' => $story->id,
                'error' => $e->getMessage(),
            ]);

            return false;
        }

        $story->forceFill(['purged_at' => now()])->save();

        return true;
    }
}
