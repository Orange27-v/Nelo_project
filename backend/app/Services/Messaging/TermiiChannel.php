<?php

declare(strict_types=1);

namespace App\Services\Messaging;

use App\Support\PhoneNumber;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Termii — WhatsApp first, SMS second.
 *
 * Nelo is a WhatsApp-first product (doc.md:88), and the number being verified
 * *is* the customer's WhatsApp number, so the code should arrive where they
 * already are. WhatsApp is also materially cheaper per message than a DND-route
 * SMS in Nigeria, and it is not subject to the DND blocklist that silently
 * swallows SMS to a large share of Nigerian subscribers.
 *
 * But WhatsApp delivery fails for real, ordinary reasons — the number has no
 * WhatsApp account, the customer uninstalled it, the template is rejected — so
 * a failure there falls through to SMS rather than stranding someone outside
 * the product. Nothing about that fallback is exceptional; it is the expected
 * path for a meaningful minority of signups.
 *
 * Both endpoints are /api/sms/send. The Token API (/api/sms/otp/send) is
 * deliberately not used: it generates and holds the PIN on Termii's side,
 * which would move the attempt cap and lockout off our side of the wire, and
 * it has no WhatsApp channel at all.
 */
final class TermiiChannel implements OtpChannel
{
    public const WHATSAPP = 'whatsapp';

    public const SMS = 'sms';

    public function __construct(
        private readonly string $apiKey,
        private readonly string $baseUrl,
        private readonly string $whatsappSenderId,
        private readonly string $smsSenderId,
        private readonly bool $whatsappEnabled = true,
    ) {}

    public function send(PhoneNumber $to, string $code, string $message): string
    {
        $failures = [];

        if ($this->whatsappEnabled) {
            try {
                $this->sendWhatsApp($to, $code);

                return self::WHATSAPP;
            } catch (DeliveryFailed $e) {
                // Expected often enough that it is logged as a notice, not an
                // error: a number without WhatsApp is a normal customer.
                $failures[self::WHATSAPP] = $e->attempts[self::WHATSAPP] ?? $e->getMessage();

                Log::notice('WhatsApp OTP undelivered, falling back to SMS', [
                    'to' => $to->masked(),
                    'reason' => $failures[self::WHATSAPP],
                ]);
            }
        }

        try {
            $this->sendSms($to, $message);

            return self::SMS;
        } catch (DeliveryFailed $e) {
            $failures[self::SMS] = $e->attempts[self::SMS] ?? $e->getMessage();
        }

        throw new DeliveryFailed($failures);
    }

    /**
     * The `sms` field carries the bare code, not a sentence: Termii renders it
     * into the WhatsApp template approved for the account. The docs restrict
     * it to 4–6 numeric characters, which is why `nelo.otp.length` may not
     * exceed 6 — asserted by a test rather than discovered in production.
     *
     * This endpoint is NOT enabled by default on a Termii account. Until
     * their support team activates it, every send here fails and falls
     * through to SMS.
     */
    private function sendWhatsApp(PhoneNumber $to, string $code): void
    {
        $this->post(self::WHATSAPP, [
            'to' => $this->recipient($to),
            'from' => $this->whatsappSenderId,
            'sms' => $code,
            'type' => 'plain',
            'channel' => 'whatsapp_otp',
        ]);
    }

    /**
     * The `dnd` route rather than `generic`.
     *
     * Nigerian networks blocklist promotional traffic on `generic`, and a
     * large share of subscribers are on that list. A verification code is
     * transactional and belongs on the route that reaches them — an
     * undelivered code is an account nobody can create.
     */
    private function sendSms(PhoneNumber $to, string $message): void
    {
        $this->post(self::SMS, [
            'to' => $this->recipient($to),
            'from' => $this->smsSenderId,
            'sms' => $message,
            'type' => 'plain',
            'channel' => 'dnd',
        ]);
    }

    private function post(string $channel, array $payload): void
    {
        try {
            $response = Http::acceptJson()
                ->timeout(15)
                // One retry. A duplicate code is a billed message and a second
                // code in the customer's hand, so this is not a place to be
                // generous.
                ->retry(1, 500, throw: false)
                ->post("{$this->baseUrl}/api/sms/send", [
                    'api_key' => $this->apiKey,
                    ...$payload,
                ]);
        } catch (ConnectionException $e) {
            throw new DeliveryFailed([$channel => $e->getMessage()]);
        }

        if ($reason = $this->rejection($response)) {
            throw new DeliveryFailed([$channel => $reason]);
        }
    }

    /**
     * Termii answers 200 with an error body on a rejected send, so the status
     * code alone does not tell you the message went anywhere. A send counts
     * only when it comes back with `code: ok` and an id.
     *
     * @return string|null the reason it was rejected, or null when accepted
     */
    private function rejection(Response $response): ?string
    {
        if ($response->failed()) {
            return $response->json('message') ?? "HTTP {$response->status()}";
        }

        $body = $response->json();

        if (($body['code'] ?? null) === 'ok' && ! empty($body['message_id'])) {
            return null;
        }

        return $body['message'] ?? 'rejected without a reason';
    }

    /** Termii wants the international number with no leading '+'. */
    private function recipient(PhoneNumber $to): string
    {
        return ltrim((string) $to, '+');
    }
}
