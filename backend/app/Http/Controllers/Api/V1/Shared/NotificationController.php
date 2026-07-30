<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Http\Controllers\Controller;
use App\Http\Requests\Notifications\RegisterPushTokenRequest;
use App\Models\PushToken;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Notifications\DatabaseNotification;

/**
 * The inbox, and where to push.
 *
 * Shared rather than per-profile because one account holds both sides, but
 * every read is scoped to the profile the current token was minted for — a
 * merchant must not open their dashboard to "your reward cleared".
 */
final class NotificationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $notifications = $this->scoped($request)
            ->latest('created_at')
            ->paginate(30)
            ->through(fn (DatabaseNotification $notification) => [
                'id' => $notification->id,
                'title' => $notification->data['title'] ?? '',
                'body' => $notification->data['body'] ?? '',
                // Where tapping it goes. A notification with nowhere to go is
                // one somebody reads and then has to hunt for.
                'route' => $notification->data['route'] ?? null,
                'payload' => $notification->data['payload'] ?? [],
                'read_at' => $notification->read_at?->toIso8601String(),
                'created_at' => $notification->created_at?->toIso8601String(),
            ]);

        return response()->json($notifications);
    }

    /** The badge. Cheap enough to poll, and it drives the dot on the bell. */
    public function unreadCount(Request $request): JsonResponse
    {
        return response()->json([
            'unread' => $this->scoped($request)->whereNull('read_at')->count(),
        ]);
    }

    public function markRead(Request $request, string $notification): JsonResponse
    {
        // Scoped, so an id from the other profile — or somebody else's — finds
        // nothing rather than being marked read.
        $row = $this->scoped($request)->whereKey($notification)->first();

        $row?->markAsRead();

        return response()->json(status: 204);
    }

    public function markAllRead(Request $request): JsonResponse
    {
        $this->scoped($request)->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(status: 204);
    }

    /**
     * Register this device for push.
     *
     * Upserts on the token, which is unique across the whole table: a shared
     * phone where one person signs in after another must not keep sending the
     * first person's notifications to the second.
     */
    public function registerToken(RegisterPushTokenRequest $request): JsonResponse
    {
        $token = PushToken::updateOrCreate(
            ['token' => $request->string('token')->toString()],
            [
                'user_id' => $request->user()->id,
                'platform' => $request->string('platform')->toString(),
                'device_name' => $request->string('device_name')->toString() ?: null,
                // A re-registration is proof the device is alive, whatever
                // happened on the last send.
                'failure_count' => 0,
                'last_used_at' => now(),
            ],
        );

        return response()->json(['id' => $token->id], 201);
    }

    /**
     * Stop pushing to this device.
     *
     * Called on sign-out. Without it, the next person to use the phone gets
     * the last person's notifications.
     */
    public function forgetToken(Request $request): JsonResponse
    {
        $request->user()->pushTokens()
            ->where('token', $request->string('token')->toString())
            ->delete();

        return response()->json(status: 204);
    }

    /**
     * This account's notifications, for the profile currently signed in.
     *
     * @return Builder<DatabaseNotification>
     */
    private function scoped(Request $request)
    {
        $user = $request->user();

        return DatabaseNotification::query()
            ->where('notifiable_type', $user->getMorphClass())
            ->where('notifiable_id', $user->id)
            ->where('audience', $user->active_profile);
    }
}
