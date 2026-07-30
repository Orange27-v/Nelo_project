<?php

declare(strict_types=1);

namespace App\Notifications;

use App\Models\User;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Notification;

/**
 * Everything Nelo sends, in one shape.
 *
 * Two decisions live here rather than in each notification:
 *
 * **Audience.** One account can hold both a customer and a business profile,
 * so every notification declares which side it belongs to. A merchant opening
 * their dashboard must not find "your reward cleared" waiting for them, and a
 * customer must not be told their sync budget is low.
 *
 * **The inbox is the product; push is a courtesy.** The database channel
 * always runs. Push only runs where the person allowed it and a device is
 * registered — so a failed or disabled push costs a notification nothing, and
 * nothing important is ever *only* a push.
 */
abstract class NeloNotification extends Notification implements ShouldQueue
{
    use Queueable;

    public const CUSTOMER = 'customer';

    public const BUSINESS = 'business';

    /** Which side of the account this belongs to. */
    abstract public function audience(): string;

    /** The line the inbox row shows. */
    abstract public function title(): string;

    abstract public function body(): string;

    /**
     * Where tapping it should go, as a route the app understands.
     *
     * A notification with nowhere to go is one somebody reads and then has to
     * hunt for, so this is not optional.
     */
    abstract public function route(): string;

    /**
     * Extra payload for the app — ids, amounts. Kept small: FCM caps a data
     * message at 4KB, and anything larger belongs behind the route.
     *
     * @return array<string, scalar>
     */
    public function payload(): array
    {
        return [];
    }

    /**
     * Whether this is worth interrupting somebody for.
     *
     * Money moving and somebody waiting on a reply are. A story being approved
     * is not — it goes to the inbox and is found when they next look.
     */
    public function isPushWorthy(): bool
    {
        return true;
    }

    /** @return list<string> */
    public function via(User $notifiable): array
    {
        $channels = [NeloDatabaseChannel::class];

        if ($this->isPushWorthy()
            && $notifiable->notification_permission
            && $notifiable->pushTokens()->exists()
        ) {
            $channels[] = FcmChannel::class;
        }

        return $channels;
    }

    /** @return array<string, mixed> */
    public function toDatabase(User $notifiable): array
    {
        return [
            'title' => $this->title(),
            'body' => $this->body(),
            'route' => $this->route(),
            'payload' => $this->payload(),
        ];
    }
}
