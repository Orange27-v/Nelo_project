<?php

declare(strict_types=1);

namespace App\Jobs;

use App\Domain\Rewards\ClearReward;
use App\Models\Reward;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

/**
 * Clears one matured reward.
 *
 * Unique per reward, and ClearReward re-checks under a lock anyway, so a
 * double dispatch is a no-op rather than a double payment. Belt and braces on
 * purpose: this job moves money.
 */
class ClearMaturedReward implements ShouldBeUnique, ShouldQueue
{
    use Queueable;

    public int $tries = 5;

    /** A blip downstream should not burn all the retries in five seconds. */
    public array $backoff = [10, 60, 300, 900];

    public function __construct(public readonly int $rewardId) {}

    public function uniqueId(): string
    {
        return (string) $this->rewardId;
    }

    public function handle(ClearReward $clear): void
    {
        $reward = Reward::find($this->rewardId);

        if ($reward === null) {
            return;
        }

        $clear($reward);
    }
}
