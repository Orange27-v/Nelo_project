<?php

declare(strict_types=1);

namespace App\Notifications\Events;

use App\Notifications\NeloNotification;
use App\Support\Money;

/**
 * A withdrawal reached the bank, or did not.
 *
 * Both are push-worthy. Somebody who withdrew is waiting on it, and a failure
 * needs acting on rather than discovering.
 */
final class PayoutSettled extends NeloNotification
{
    public function __construct(
        private readonly Money $amount,
        private readonly string $bank,
        private readonly bool $succeeded,
        private readonly ?string $reason = null,
    ) {}

    public function audience(): string
    {
        return self::CUSTOMER;
    }

    public function title(): string
    {
        return $this->succeeded
            ? "{$this->amount->format()} sent"
            : 'Your withdrawal did not go through';
    }

    public function body(): string
    {
        if ($this->succeeded) {
            return "It should reach your {$this->bank} account shortly.";
        }

        // The money is back in the wallet by the time this is sent — the
        // reversal happens in the same transaction as the failure — so saying
        // so removes the obvious worry.
        return ($this->reason ?? 'Your bank did not accept the transfer.')
            .' The money is back in your Nelo balance.';
    }

    public function route(): string
    {
        return '/wallet';
    }

    public function payload(): array
    {
        return ['amount_kobo' => $this->amount->kobo, 'succeeded' => $this->succeeded];
    }
}
