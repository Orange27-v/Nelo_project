<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Webhooks;

use App\Domain\Stories\PublishStory;
use App\Http\Controllers\Controller;
use App\Models\Story;
use App\Models\WebhookEvent;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Cloudflare Stream webhook endpoint.
 *
 * Cloudflare notifies us when video transcoding finishes. Webhooks are cryptographically
 * verified using HMAC-SHA256 via the `Webhook-Signature` header (time=<timestamp>,sig1=<signature>).
 *
 * This endpoint moves the story from `uploading` to `ready` via `PublishStory`.
 */
final class CloudflareWebhookController extends Controller
{
    public function __invoke(Request $request, PublishStory $publish): JsonResponse
    {
        $secret = (string) config('services.cloudflare.stream.webhook_secret');

        if ($secret !== '') {
            $sigHeader = (string) $request->header('Webhook-Signature', '');
            if (! $this->verifySignature($sigHeader, $request->getContent(), $secret)) {
                Log::warning('Cloudflare webhook rejected: invalid signature', ['ip' => $request->ip()]);

                return response()->json(['error' => 'invalid_signature'], 401);
            }
        }

        /** @var array<string, mixed> $payload */
        $payload = $request->all();
        $uid = (string) ($payload['uid'] ?? '');

        // Determine state from Cloudflare payload
        $state = (string) (
            $payload['status']['state']
            ?? (($payload['readyToStream'] ?? false) === true ? 'ready' : 'inprogress')
        );

        if ($uid === '') {
            return response()->json(['error' => 'missing_uid'], 422);
        }

        $fingerprint = hash('sha256', "cloudflare:{$uid}:{$state}");

        try {
            $record = WebhookEvent::create([
                'provider' => 'cloudflare',
                'event' => "video.{$state}",
                'fingerprint' => $fingerprint,
                'payload' => $payload,
                'received_at' => now(),
            ]);
        } catch (QueryException $e) {
            if ($e->getCode() !== '23000') {
                throw $e;
            }

            $record = WebhookEvent::where('provider', 'cloudflare')
                ->where('fingerprint', $fingerprint)
                ->first();

            if ($record?->isProcessed()) {
                return response()->json(['status' => 'duplicate']);
            }

            if ($record === null) {
                throw $e;
            }
        }

        $story = Story::where('bunny_video_id', $uid)->first();

        if ($story === null) {
            Log::warning('Cloudflare webhook for an unknown video', ['video' => $uid]);
            $record->forceFill(['processed_at' => now()])->save();

            return response()->json(['status' => 'unknown']);
        }

        try {
            if ($state === 'ready') {
                $publish($story);
            } elseif ($state === 'error') {
                $story->forceFill(['status' => Story::REJECTED])->save();
            }

            $record->forceFill(['processed_at' => now()])->save();
        } catch (Throwable $e) {
            $record->forceFill(['error' => $e->getMessage()])->save();
            Log::error('Cloudflare webhook failed', ['video' => $uid, 'error' => $e->getMessage()]);

            return response()->json(['error' => 'processing_failed'], 500);
        }

        return response()->json(['status' => 'processed']);
    }

    /**
     * Verifies the Cloudflare Stream Webhook-Signature header.
     *
     * Format: time=<timestamp>,sig1=<signature>
     */
    private function verifySignature(string $header, string $content, string $secret): bool
    {
        if ($header === '') {
            return false;
        }

        $parts = [];
        foreach (explode(',', $header) as $item) {
            $pair = explode('=', trim($item), 2);
            if (count($pair) === 2) {
                $parts[$pair[0]] = $pair[1];
            }
        }

        $time = $parts['time'] ?? null;
        $sig1 = $parts['sig1'] ?? null;

        if ($time === null || $sig1 === null) {
            return false;
        }

        // 5-minute replay tolerance window
        if (abs(time() - (int) $time) > 300) {
            return false;
        }

        $expected = hash_hmac('sha256', "{$time}.{$content}", $secret);

        return hash_equals($expected, $sig1);
    }
}
