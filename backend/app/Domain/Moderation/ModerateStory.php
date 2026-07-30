<?php

declare(strict_types=1);

namespace App\Domain\Moderation;

use App\Models\Admin;
use App\Models\Story;
use App\Notifications\Events\StoryReviewed;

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

        $this->tell($story, approved: true);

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

        $this->tell($story, approved: false, note: $note);

        return $story->fresh();
    }

    /**
     * Tell the merchant.
     *
     * An approval is not pushed — it is good news that keeps. A rejection is,
     * because their story is not running and the window they believe is
     * ticking is not.
     */
    private function tell(Story $story, bool $approved, ?string $note = null): void
    {
        $story->loadMissing('business.user');

        $story->business->user->notify(
            new StoryReviewed($story->id, $approved, $note)
        );
    }
}
