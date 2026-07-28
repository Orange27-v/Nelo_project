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
 * Bunny Stream telling us an encode finished.
 *
 * Bunny does not sign its webhooks the way Paystack does, so the URL carries
 * a shared secret instead. That is weaker, which is why this endpoint can only
 * ever move a story from "still encoding" to "encoded" — it cannot publish
 * anything to customers on its own, because moderation is a separate gate.
 * The worst a forged call can do is mark a video ready that is not.
 */
final class BunnyWebhookController extends Controller
{
    /** Bunny's status codes; 3 and 4 are finished and playable. */
    private const FINISHED = [3, 4];

    private const FAILED = 5;

    public function __invoke(Request $request, PublishStory $publish): JsonResponse
    {
        $secret = (string) config('services.bunny.webhook_secret');

        if ($secret === '' || ! hash_equals($secret, (string) $request->query('secret'))) {
            Log::warning('Bunny webhook rejected: bad secret', ['ip' => $request->ip()]);

            return response()->json(['error' => 'invalid_secret'], 401);
        }

        $payload = $request->all();
        $videoId = (string) ($payload['VideoGuid'] ?? $payload['videoGuid'] ?? '');
        $status = (int) ($payload['Status'] ?? $payload['status'] ?? 0);

        $fingerprint = hash('sha256', $videoId.':'.$status);

        try {
            $record = WebhookEvent::create([
                'provider' => 'bunny',
                'event' => "video.status.{$status}",
                'fingerprint' => $fingerprint,
                'payload' => $payload,
                'received_at' => now(),
            ]);
        } catch (QueryException $e) {
            if ($e->getCode() !== '23000') {
                throw $e;
            }

            $record = WebhookEvent::where('provider', 'bunny')
                ->where('fingerprint', $fingerprint)
                ->first();

            // A true replay of finished work. Seen-but-unfinished falls
            // through, because that is the retry we asked for — see the
            // Paystack controller for the reasoning.
            if ($record?->isProcessed()) {
                return response()->json(['status' => 'duplicate']);
            }

            if ($record === null) {
                throw $e;
            }
        }

        $story = Story::where('bunny_video_id', $videoId)->first();

        if ($story === null) {
            Log::warning('Bunny webhook for an unknown video', ['video' => $videoId]);

            // Terminal: retrying will not make it exist.
            $record->forceFill(['processed_at' => now()])->save();

            return response()->json(['status' => 'unknown']);
        }

        try {
            if (in_array($status, self::FINISHED, true)) {
                // The clock starts here, not at upload — a merchant should
                // not lose the minutes their video spent encoding.
                $publish($story);
            } elseif ($status === self::FAILED) {
                $story->forceFill(['status' => Story::REJECTED])->save();
            }
        } catch (Throwable $e) {
            $record->forceFill(['error' => $e->getMessage()])->save();

            Log::error('Bunny webhook failed', ['video' => $videoId, 'error' => $e->getMessage()]);

            // Come back: otherwise a story stays stuck in `uploading` and the
            // merchant's paid window never opens.
            return response()->json(['status' => 'retry'], 500);
        }

        $record->forceFill(['processed_at' => now(), 'error' => null])->save();

        return response()->json(['status' => 'ok']);
    }
}
