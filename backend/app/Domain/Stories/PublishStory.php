<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;
use App\Services\Media\BunnyStream;
use App\Services\Media\CloudflareStream;
use App\Services\Media\MediaException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

/**
 * Video transcoding finished: start the clock.
 *
 * `expires_at` is set HERE, not when the upload began. A merchant whose video
 * took four minutes to encode would otherwise lose four minutes of a one-hour
 * story they paid for.
 *
 * The story still is not visible — moderation has to pass first.
 */
final class PublishStory
{
    public function __construct(
        private readonly CloudflareStream $cloudflare,
        private readonly BunnyStream $bunny,
    ) {}

    public function __invoke(Story $story): bool
    {
        /*
         * Asked before the transaction: this is a call over the network to
         * Bunny, and holding a row lock open across it would let a slow encoder
         * block every other write to the row.
         *
         * The running time matters more than it used to. It is what a
         * qualifying watch is measured against, so a video left at the column
         * default of 5 seconds would pay out on a glance.
         */
        $duration = $this->durationOf($story);

        /*
         * The only place a video's length can be enforced. The file is uploaded
         * straight to Bunny over TUS and never passes through PHP, so there is
         * no request to validate — the length is not knowable until the encode
         * is done, which is here.
         */
        $limit = (int) config('nelo.stories.max_duration_seconds');

        if ($duration > $limit) {
            Log::warning('Story rejected: over the length limit', [
                'story' => $story->id,
                'duration' => $duration,
                'limit' => $limit,
            ]);

            $story->forceFill([
                'status' => Story::REJECTED,
                'moderation_status' => Story::MODERATION_REJECTED,
                'moderation_note' => "Longer than the {$limit}-second limit.",
                'moderated_at' => now(),
            ])->save();

            return false;
        }

        return (bool) DB::transaction(function () use ($story, $duration) {
            $fresh = Story::whereKey($story->id)->lockForUpdate()->first();

            if ($fresh === null || $fresh->status !== Story::UPLOADING
                && $fresh->status !== Story::PROCESSING) {
                return false;
            }

            $lifetime = Story::lifetimeFor($fresh->plan_tier);

            $fresh->forceFill([
                'status' => Story::READY,
                'published_at' => now(),

                /*
                 * At least as long as the video runs. A 90-minute video inside
                 * a one-hour window could never be watched to the end, and a
                 * viewer who cannot finish it cannot qualify.
                 */
                'expires_at' => now()->addSeconds(max($lifetime, $duration)),
            ] + ($duration > 0 ? ['duration_seconds' => $duration] : []))->save();

            return true;
        });
    }

    /**
     * The encoded running time, or 0 if Bunny cannot tell us.
     *
     * A failure here must not strand the story in `uploading` — the merchant
     * paid for a window that would never open. Publishing with the length
     * unknown is the lesser problem: the story plays, and a qualifying watch is
     * measured against whatever length we do have.
     */
    private function durationOf(Story $story): int
    {
        if ($story->kind !== Story::VIDEO || $story->bunny_video_id === null) {
            return 0;
        }

        $useCloudflare = (string) config('services.cloudflare.stream.account_id') !== '';

        try {
            return $useCloudflare
                ? $this->cloudflare->durationSeconds($story->bunny_video_id)
                : $this->bunny->durationSeconds($story->bunny_video_id);
        } catch (MediaException $e) {
            Log::warning('Could not read the encoded length', [
                'story' => $story->id,
                'error' => $e->getMessage(),
            ]);

            return 0;
        }
    }
}
