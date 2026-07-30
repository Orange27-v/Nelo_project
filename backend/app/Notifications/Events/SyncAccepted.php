<?php

declare(strict_types=1);

namespace App\Notifications\Events;

use App\Notifications\NeloNotification;

/**
 * The other side said yes.
 *
 * Sent to whichever party did NOT do the accepting — the one who has been
 * waiting. Push-worthy because there is now a contact to save, and on the
 * merchant's side because they have just been charged.
 */
final class SyncAccepted extends NeloNotification
{
    public function __construct(
        private readonly string $counterpartyName,
        private readonly int $connectionId,
        private readonly string $side,
    ) {}

    public function audience(): string
    {
        return $this->side;
    }

    public function title(): string
    {
        return "{$this->counterpartyName} accepted your sync";
    }

    public function body(): string
    {
        return $this->side === self::CUSTOMER
            ? 'They are saved to your contacts, and your reward has started clearing.'
            : 'They are saved to your contacts. Open Nelo to check they came through.';
    }

    public function route(): string
    {
        return '/syncs/connections';
    }

    public function payload(): array
    {
        return ['connection_id' => $this->connectionId];
    }
}
