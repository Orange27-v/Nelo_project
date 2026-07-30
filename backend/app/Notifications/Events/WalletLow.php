<?php

declare(strict_types=1);

namespace App\Notifications\Events;

use App\Notifications\NeloNotification;
use App\Support\Money;

/**
 * The merchant is about to stop being able to sync.
 *
 * Push-worthy, and the one notification that is straightforwardly commercial:
 * a business that runs out mid-campaign stops reaching people without noticing
 * until their numbers drop.
 */
final class WalletLow extends NeloNotification
{
    public function __construct(
        private readonly Money $balance,
        private readonly int $syncsLeft,
    ) {}

    public function audience(): string
    {
        return self::BUSINESS;
    }

    public function title(): string
    {
        return $this->syncsLeft === 0
            ? 'You cannot sync with anyone'
            : "Only {$this->syncsLeft} syncs left";
    }

    public function body(): string
    {
        return "Your balance is {$this->balance->format()}. Top up to keep reaching customers.";
    }

    public function route(): string
    {
        return '/business/wallet';
    }

    public function payload(): array
    {
        return ['syncs_left' => $this->syncsLeft];
    }
}
