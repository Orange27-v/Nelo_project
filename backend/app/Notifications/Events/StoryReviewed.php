<?php

declare(strict_types=1);

namespace App\Notifications\Events;

use App\Notifications\NeloNotification;

/**
 * A story cleared moderation, or did not.
 *
 * An approval is not pushed — it is good news that keeps, and the merchant
 * will see it next time they open the app. A rejection is, because their story
 * is not running and the clock they thought was ticking is not.
 */
final class StoryReviewed extends NeloNotification
{
    public function __construct(
        private readonly int $storyId,
        private readonly bool $approved,
        private readonly ?string $note = null,
    ) {}

    public function audience(): string
    {
        return self::BUSINESS;
    }

    public function isPushWorthy(): bool
    {
        return ! $this->approved;
    }

    public function title(): string
    {
        return $this->approved ? 'Your story is live' : 'Your story was not approved';
    }

    public function body(): string
    {
        if ($this->approved) {
            return 'Customers in your categories can see it now.';
        }

        return $this->note ?? 'It did not meet our content rules, so it has not been posted.';
    }

    public function route(): string
    {
        return '/business/stories';
    }

    public function payload(): array
    {
        return ['story_id' => $this->storyId, 'approved' => $this->approved];
    }
}
