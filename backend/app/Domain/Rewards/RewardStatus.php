<?php

declare(strict_types=1);

namespace App\Domain\Rewards;

/**
 * pending → cleared | forfeited. There is no path back out of a terminal
 * state: R4 says cleared money is never clawed back, and a forfeited reward
 * cannot be revived because R5 forbids a second one for the same business.
 */
enum RewardStatus: string
{
    case Pending = 'pending';
    case Cleared = 'cleared';
    case Forfeited = 'forfeited';

    public function isTerminal(): bool
    {
        return $this !== self::Pending;
    }
}
