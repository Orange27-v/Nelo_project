<?php

declare(strict_types=1);

namespace App\Domain\Moderation;

use App\Models\Admin;
use App\Models\Story;

/**
 * The gate between an uploaded story and the customer feed.
 */
final class ModerateStory
{
    public function approve(Story $story, Admin $admin): Story
    {
        $story->forceFill([
            'moderation_status' => Story::MODERATION_APPROVED,
            'moderated_at' => now(),
        ])->save();

        activity()->causedBy($admin)->performedOn($story)->log('story.approved');

        return $story->fresh();
    }

    public function reject(Story $story, Admin $admin, string $note): Story
    {
        // Rejected, not deleted — the record of what was posted has to
        // survive the takedown.
        $story->forceFill([
            'moderation_status' => Story::MODERATION_REJECTED,
            'moderation_note' => $note,
            'moderated_at' => now(),
            'expires_at' => now(),
        ])->save();

        activity()->causedBy($admin)->performedOn($story)
            ->withProperties(['note' => $note])->log('story.rejected');

        return $story->fresh();
    }
}
