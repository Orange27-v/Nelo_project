<?php

declare(strict_types=1);

namespace App\Domain\Rewards;

use App\Jobs\ClearMaturedReward;
use App\Models\Reward;

/**
 * Finds rewards whose window has closed and queues each one for clearing.
 *
 * Rewards mature against the wall clock, so nothing in the app can be what
 * triggers this — a customer who does not open Nelo for a week must still
 * find the money waiting. R9 asks the client to sweep on resume; running it
 * here on a schedule means the client never has to, and its check becomes a
 * plain refresh.
 *
 * Chunked and queued one job per reward, so a thousand maturing at once do not
 * become one transaction that either all works or all fails.
 */
final class SweepMaturedRewards
{
    /** @return int how many were queued */
    public function __invoke(): int
    {
        $queued = 0;

        Reward::matured()
            ->orderBy('id')
            ->chunkById(200, function ($rewards) use (&$queued) {
                foreach ($rewards as $reward) {
                    ClearMaturedReward::dispatch($reward->id);
                    $queued++;
                }
            });

        return $queued;
    }
}
