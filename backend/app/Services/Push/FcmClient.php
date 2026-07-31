<?php

declare(strict_types=1);

namespace App\Services\Push;

use App\Models\PushToken;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Firebase Cloud Messaging, v1 API.
 *
 * The v1 API rather than the legacy server key, because the legacy endpoint is
 * retired and its shared secret could send to anyone's device if it leaked.
 * v1 signs each request with a short-lived OAuth token minted from a service
 * account, so the credential on disk is useless without also being able to
 * reach Google.
 *
 * Nothing here throws at the caller. A push that does not arrive is a
 * disappointment; a push that takes down the request that triggered it is a
 * bug — and the inbox row is already written by the time this runs.
 */
final class FcmClient
{
    private const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

    public function __construct(
        private readonly GoogleAccessToken $tokens,
    ) {}

    public function isConfigured(): bool
    {
        return $this->projectId() !== null && $this->tokens->isConfigured();
    }

    /**
     * Send to one device.
     *
     * @param  array<string, string>  $data
     * @return bool whether the token is still worth keeping
     */
    public function send(
        PushToken $token,
        string $title,
        string $body,
        array $data = [],
    ): bool {
        if (! $this->isConfigured()) {
            // Not an error worth shouting about: push is simply not set up in
            // this environment, and the inbox has the notification either way.
            return true;
        }

        try {
            $response = $this->request()->post(
                "https://fcm.googleapis.com/v1/projects/{$this->projectId()}/messages:send",
                ['message' => $this->message($token, $title, $body, $data)],
            );
        } catch (ConnectionException $e) {
            Log::warning('FCM unreachable', ['error' => $e->getMessage()]);

            // Google being unreachable says nothing about the token.
            return true;
        } catch (Throwable $e) {
            Log::warning('FCM send failed', ['error' => $e->getMessage()]);

            return true;
        }

        if ($response->successful()) {
            return true;
        }

        $status = $response->json('error.status');

        // The two answers that mean the device is genuinely gone — uninstalled,
        // restored onto a new phone, or a token that was never ours. Retrying
        // these forever is how a push queue silently fills with corpses.
        if (in_array($status, ['NOT_FOUND', 'UNREGISTERED', 'INVALID_ARGUMENT'], true)) {
            return false;
        }

        Log::warning('FCM rejected a message', [
            'status' => $status,
            'code' => $response->status(),
        ]);

        return true;
    }

    /**
     * @param  array<string, string>  $data
     * @return array<string, mixed>
     */
    private function message(
        PushToken $token,
        string $title,
        string $body,
        array $data,
    ): array {
        return [
            'token' => $token->token,

            // A notification block so the OS draws it while the app is closed,
            // plus a data block the app reads when it is open. Sending only
            // data would mean nothing appears unless the app is running.
            'notification' => ['title' => $title, 'body' => $body],

            // FCM requires every data value to be a string.
            'data' => array_map(static fn ($value) => (string) $value, $data),

            'android' => [
                'priority' => 'high',
                'notification' => [
                    'channel_id' => 'nelo_default',

                    // Named explicitly rather than left to the manifest
                    // default. Android keeps only the alpha channel of a small
                    // icon, so the launcher icon would arrive as a white
                    // square; ic_notification is drawn for that rule.
                    'icon' => 'ic_notification',
                    'color' => '#01AE66',

                    // Tapping opens the app rather than doing nothing; the
                    // route in `data` decides where inside it lands.
                    'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                ],
            ],

            'apns' => [
                'headers' => ['apns-priority' => '10'],
                'payload' => ['aps' => ['sound' => 'default']],
            ],
        ];
    }

    private function request(): PendingRequest
    {
        return Http::withToken($this->tokens->get(self::SCOPE))
            ->acceptJson()
            ->timeout(10)
            // One retry only. Push is best-effort and the queue worker will
            // come back around; hammering FCM helps nobody.
            ->retry(2, 500, throw: false);
    }

    private function projectId(): ?string
    {
        $id = config('services.fcm.project_id');

        return is_string($id) && $id !== '' ? $id : null;
    }
}
