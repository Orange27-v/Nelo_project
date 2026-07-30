<?php

declare(strict_types=1);

namespace App\Notifications;

use App\Models\PushToken;
use App\Models\User;
use App\Services\Push\FcmClient;

/**
 * Push, to every device an account has registered.
 *
 * Runs after the inbox row is already written, and cannot undo it. A token
 * that FCM says is dead is deleted rather than retried — a push queue that
 * keeps trying uninstalled apps grows quietly forever and slows down the
 * devices that are still there.
 */
final class FcmChannel
{
    public function __construct(private readonly FcmClient $fcm) {}

    public function send(User $notifiable, NeloNotification $notification): void
    {
        $tokens = $notifiable->pushTokens()->get();

        foreach ($tokens as $token) {
            $alive = $this->fcm->send(
                token: $token,
                title: $notification->title(),
                body: $notification->body(),
                data: [
                    'route' => $notification->route(),
                    'audience' => $notification->audience(),
                    ...$notification->payload(),
                ],
            );

            $alive
                ? $token->forceFill([
                    'failure_count' => 0,
                    'last_used_at' => now(),
                ])->save()
                : $this->retire($token);
        }
    }

    /**
     * Drop a device FCM has told us is gone.
     *
     * Deleted rather than flagged: the token is worthless, it is the unique
     * key, and keeping it would block the same device from registering again
     * after a reinstall.
     */
    private function retire(PushToken $token): void
    {
        $token->delete();
    }
}
