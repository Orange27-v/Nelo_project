<?php

declare(strict_types=1);

namespace App\Notifications\Events;

use App\Models\Business;
use App\Notifications\NeloNotification;
use App\Support\Money;

/**
 * A business has asked to connect.
 *
 * Push-worthy: somebody is waiting on an answer, the request expires in
 * fourteen days, and accepting is how the customer earns.
 */
final class SyncRequested extends NeloNotification
{
    public function __construct(
        private readonly Business $business,
        private readonly int $requestId,
    ) {}

    public function audience(): string
    {
        return self::CUSTOMER;
    }

    public function title(): string
    {
        return "{$this->business->name} wants to sync";
    }

    public function body(): string
    {
        $reward = Money::fromKobo((int) config('nelo.reward_kobo'));

        return "Accept to save them to your contacts and earn {$reward->format()}.";
    }

    public function route(): string
    {
        return '/syncs/requests';
    }

    public function payload(): array
    {
        return ['request_id' => $this->requestId, 'business_id' => $this->business->id];
    }
}
