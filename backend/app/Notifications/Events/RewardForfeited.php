<?php

declare(strict_types=1);

namespace App\Notifications\Events;

use App\Notifications\NeloNotification;
use App\Support\Money;

/**
 * A reward that will not now be paid.
 *
 * Deliberately sent, and deliberately not pushed.
 *
 * Sent, because money the customer was expecting has gone and discovering that
 * silently in a wallet later is worse than being told. Not pushed, because it
 * is almost always the direct result of something they just did — they
 * unsynced — and interrupting somebody to tell them their own action had its
 * stated consequence reads as a scolding.
 */
final class RewardForfeited extends NeloNotification
{
    public function __construct(
        private readonly string $businessName,
        private readonly Money $amount,
    ) {}

    public function audience(): string
    {
        return self::CUSTOMER;
    }

    public function isPushWorthy(): bool
    {
        return false;
    }

    public function title(): string
    {
        return 'Reward not paid';
    }

    public function body(): string
    {
        return "The {$this->amount->format()} for {$this->businessName} was not paid, "
            .'because the connection ended before it cleared.';
    }

    public function route(): string
    {
        return '/wallet';
    }
}
