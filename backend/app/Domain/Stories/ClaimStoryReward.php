<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;
use App\Models\StoryCampaign;
use App\Models\StoryView;
use App\Models\StoryViewReward;
use App\Models\User;
use App\Models\ViewRate;

/**
 * Result of attempting to claim a reward for watching a story.
 */
final class ClaimResult
{
    private function __construct(
        public readonly string $status,
        public readonly ?StoryViewReward $reward = null,
        public readonly ?string $message = null,
    ) {}

    public static function success(StoryViewReward $reward): self
    {
        return new self('success', $reward);
    }

    public static function notQualified(): self
    {
        return new self('not_qualified', message: 'You have not completed watching this story.');
    }

    public static function alreadyClaimed(): self
    {
        return new self('already_claimed', message: 'Reward has already been claimed for this story.');
    }

    public static function inactive(): self
    {
        return new self('inactive', message: 'Story rewards are currently inactive.');
    }

    public static function exhausted(): self
    {
        return new self('exhausted', message: "This story's campaign reward pool has ended.");
    }

    public static function capReached(): self
    {
        return new self('cap_reached', message: 'Daily reward limit reached.');
    }

    public static function emulatorBlocked(): self
    {
        return new self('emulator_blocked', message: 'Rewards are only available on physical mobile devices.');
    }

    public static function multiAccountBlocked(): self
    {
        return new self('multi_account_blocked', message: 'Multiple accounts detected on this device. Claim blocked.');
    }

    public function isSuccess(): bool
    {
        return $this->status === 'success';
    }
}

/**
 * Explicit user claim for a qualified story view.
 *
 * Verifies that the viewer has completed watching the story, ensures the reward
 * has not already been claimed, checks device integrity (emulator and multi-account
 * blocks), and commits the spend against the campaign.
 */
final class ClaimStoryReward
{
    public function __construct(private readonly ChargeQualifiedView $charge) {}

    public function __invoke(
        Story $story,
        User $user,
        ?string $deviceFingerprint = null,
        bool $isPhysical = true,
        string $platform = 'android',
        ?string $deviceModel = null,
    ): ClaimResult {
        $rate = ViewRate::current();
        if (! $rate->is_active) {
            return ClaimResult::inactive();
        }

        // 1. Emulator Protection
        if (! $isPhysical) {
            return ClaimResult::emulatorBlocked();
        }

        // 2. Multi-Account / Single Device Policy
        if ($deviceFingerprint !== null && $deviceFingerprint !== '') {
            if (\App\Models\UserDevice::hasOtherActiveAccount($deviceFingerprint, $user->id)) {
                return ClaimResult::multiAccountBlocked();
            }
        }

        // 3. Watch qualification check
        $view = StoryView::where('story_id', $story->id)
            ->where('user_id', $user->id)
            ->first();

        if ($view === null || ! $view->hasQualified()) {
            return ClaimResult::notQualified();
        }

        // 4. Duplicate claim prevention
        if (StoryViewReward::where('story_view_id', $view->id)->exists()) {
            return ClaimResult::alreadyClaimed();
        }

        // 5. Campaign availability check
        $campaign = StoryCampaign::where('story_id', $story->id)->first();
        if ($campaign === null || ! $campaign->isRunning()) {
            return ClaimResult::exhausted();
        }

        // 6. Charge campaign and credit user
        $reward = ($this->charge)($view);

        if ($reward === null) {
            if (! $campaign->fresh()->isRunning()) {
                return ClaimResult::exhausted();
            }

            return ClaimResult::capReached();
        }

        // 7. Track device binding upon successful claim
        if ($deviceFingerprint !== null && $deviceFingerprint !== '') {
            \App\Models\UserDevice::updateOrCreate(
                ['user_id' => $user->id, 'device_fingerprint' => $deviceFingerprint],
                [
                    'platform' => $platform,
                    'device_model' => $deviceModel,
                    'is_physical' => $isPhysical,
                    'last_active_at' => now(),
                    'last_claimed_at' => now(),
                ]
            );
        }

        return ClaimResult::success($reward);
    }
}
