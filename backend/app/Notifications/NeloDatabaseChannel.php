<?php

declare(strict_types=1);

namespace App\Notifications;

use Illuminate\Notifications\Channels\DatabaseChannel;
use Illuminate\Notifications\Notification;

/**
 * Laravel's database channel, plus the `audience` column.
 *
 * One account can hold both profiles, and the inbox is filtered by which side
 * you are signed in as — so the column has to be written at the same moment
 * the row is, not patched on afterwards where a failure would leave a
 * notification addressed to nobody.
 */
final class NeloDatabaseChannel extends DatabaseChannel
{
    /**
     * @param  mixed  $notifiable
     * @return array<string, mixed>
     */
    protected function buildPayload($notifiable, Notification $notification): array
    {
        return [
            ...parent::buildPayload($notifiable, $notification),
            'audience' => $notification instanceof NeloNotification
                ? $notification->audience()
                : NeloNotification::CUSTOMER,
        ];
    }
}
