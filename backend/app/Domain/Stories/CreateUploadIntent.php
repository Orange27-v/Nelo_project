<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Business;
use App\Models\Story;
use App\Services\Media\BunnyStream;

/**
 * Reserve a video at Bunny and hand the device what it needs to upload.
 *
 * The story row is created first, in `uploading`, so an upload that is
 * abandoned halfway leaves something to clean up rather than an orphaned
 * video at Bunny with no idea who it belonged to.
 *
 * Nothing is playable yet: the webhook flips it to `ready` once Bunny has
 * finished encoding.
 */
final class CreateUploadIntent
{
    public function __construct(private readonly BunnyStream $stream) {}

    /** @return array{story: Story, upload: array<string, mixed>} */
    public function __invoke(
        Business $business,
        string $planTier,
        ?string $caption = null,
    ): array {
        $story = Story::create([
            'business_id' => $business->id,
            'kind' => Story::VIDEO,
            'caption' => $caption,
            'status' => Story::UPLOADING,
            'moderation_status' => Story::MODERATION_PENDING,
            'plan_tier' => $planTier,
        ]);

        $upload = $this->stream->createUploadIntent(
            title: "{$business->name} #{$story->id}",
        );

        $story->forceFill(['bunny_video_id' => $upload['video_id']])->save();

        return ['story' => $story->fresh(), 'upload' => $upload];
    }
}
