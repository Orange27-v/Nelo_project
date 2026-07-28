<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Webhooks;

use App\Domain\Payments\HandlePaystackEvent;
use App\Http\Controllers\Controller;
use App\Models\WebhookEvent;
use App\Services\Payments\PaystackClient;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Paystack calling us.
 *
 * Three things happen in order, and the order matters:
 *
 *  1. **Verify the signature** over the RAW body, before the payload is
 *     trusted for anything at all. An unsigned webhook is an anonymous
 *     stranger asking us to credit a wallet.
 *  2. **Record the delivery.** The unique fingerprint stops a replay of work
 *     already *done* — but see below, because "seen" and "done" are not the
 *     same thing.
 *  3. **Act**, and answer with a status that tells Paystack whether to try
 *     again.
 *
 * The distinction in step 3 is the whole point:
 *
 *  - **200 for anything terminal** — processed, or understood and not
 *    actionable (an event naming a reference we do not have). Retrying will
 *    not make an unknown reference exist, and an endless retry loop hides
 *    the real problem.
 *  - **500 when processing threw.** A transient failure — the database
 *    blinking, a lock timeout — must bring Paystack back. Answering 200 here
 *    would mean a merchant paid and was never credited, silently, with the
 *    only trace a log line.
 *
 * And because a retry of a failed delivery carries the same body, the
 * duplicate check has to let it through: it drops replays of work that
 * *succeeded*, not replays of work that never happened.
 */
final class PaystackWebhookController extends Controller
{
    public function __invoke(
        Request $request,
        PaystackClient $paystack,
        HandlePaystackEvent $handle,
    ): JsonResponse {
        $raw = $request->getContent();

        if (! $paystack->verifySignature($raw, $request->header('x-paystack-signature'))) {
            Log::warning('Paystack webhook rejected: bad signature', ['ip' => $request->ip()]);

            return response()->json(['error' => 'invalid_signature'], 401);
        }

        $payload = json_decode($raw, true) ?: [];
        $event = (string) ($payload['event'] ?? 'unknown');

        // Paystack sends no delivery id, so the fingerprint is a hash of the
        // body: the same delivery twice is one row.
        $fingerprint = hash('sha256', $raw);

        try {
            $record = WebhookEvent::create([
                'provider' => 'paystack',
                'event' => $event,
                'fingerprint' => $fingerprint,
                'payload' => $payload,
                'received_at' => now(),
            ]);
        } catch (QueryException $e) {
            if ($e->getCode() !== '23000') {
                throw $e;
            }

            $record = WebhookEvent::where('provider', 'paystack')
                ->where('fingerprint', $fingerprint)
                ->first();

            // Seen AND finished: this is a true replay, and reprocessing it
            // would credit a wallet a second time.
            if ($record?->isProcessed()) {
                return response()->json(['status' => 'duplicate']);
            }

            // Seen but never finished — the previous attempt failed. This is
            // the retry we asked for, so fall through and try again.
            if ($record === null) {
                throw $e;
            }
        }

        try {
            $handle($event, $payload['data'] ?? []);
        } catch (Throwable $e) {
            // Recorded against the delivery so it is visible in admin rather
            // than only in a log line nobody reads.
            $record->forceFill(['error' => $e->getMessage()])->save();

            Log::error('Paystack webhook failed', [
                'event' => $event,
                'fingerprint' => $fingerprint,
                'error' => $e->getMessage(),
            ]);

            // Bring them back. The actions behind this are idempotent on our
            // own references, so a retry cannot double-apply anything that
            // did land before the failure.
            return response()->json(['status' => 'retry'], 500);
        }

        $record->forceFill(['processed_at' => now(), 'error' => null])->save();

        return response()->json(['status' => 'ok']);
    }
}
