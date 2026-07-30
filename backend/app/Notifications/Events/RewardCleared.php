<?php

declare(strict_types=1);

namespace App\Notifications\Events;

use App\Notifications\NeloNotification;
use App\Support\Money;

/**
 * Money that is now genuinely theirs.
 *
 * The most push-worthy thing this product sends: it is the moment the promise
 * made at signup is kept, and it is money that can now be withdrawn.
 */
final class RewardCleared extends NeloNotification
{
    public function __construct(
        private readonly string $businessName,
        private readonly Money $amount,
    ) {}

    public function audience(): string
    {
        return self::CUSTOMER;
    }

    public function title(): string
    {
        return "{$this->amount->format()} is yours";
    }

    public function body(): string
    {
        return "Your reward for staying synced with {$this->businessName} has cleared.";
    }

    public function route(): string
    {
        return '/wallet';
    }

    public function payload(): array
    {
        return ['amount_kobo' => $this->amount->kobo];
    }
}
