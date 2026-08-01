<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Jobs\ClearMaturedViewReward;
use App\Models\StoryViewReward;

/**
 * Finds view rewards whose window has closed and queues each one for clearing.
 *
 * Same shape as the sync sweeper, and for the same reason: rewards mature
 * against the wall clock, so nothing anybody does in the app can be what
 * triggers payment.
 *
 * Chunked and queued one job per reward. View rewards are small and numerous —
 * a busy campaign can mature thousands at once — and one transaction that
 * either all works or all fails is exactly the wrong shape for that.
 */
final class SweepMaturedViewRewards
{
    /** @return int how many were queued */
    public function __invoke(): int
    {
        $queued = 0;

        StoryViewReward::matured()
            ->orderBy('id')
            ->chunkById(200, function ($rewards) use (&$queued) {
                foreach ($rewards as $reward) {
                    ClearMaturedViewReward::dispatch($reward->id);
                    $queued++;
                }
            });

        return $queued;
    }
}
