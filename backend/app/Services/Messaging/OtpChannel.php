<?php

declare(strict_types=1);

namespace App\Services\Messaging;

use App\Support\PhoneNumber;

/**
 * Delivers a verification code to a phone number.
 *
 * Both the code and the surrounding message are passed, because the two
 * channels want different things: Termii's WhatsApp OTP endpoint takes the
 * bare code and renders it into an approved WhatsApp template on their side,
 * while SMS takes the whole sentence. An implementation uses whichever it
 * needs.
 *
 * The code is generated and hashed by us either way — see RequestOtp. Termii
 * also offers a Token API that generates and verifies the PIN on their
 * servers, but it does not support WhatsApp, and it would move the attempt
 * cap and lockout off our side of the wire. Delivery is theirs; the secret
 * stays ours.
 */
interface OtpChannel
{
    /**
     * @return string the channel that actually delivered it, for the audit trail
     *
     * @throws DeliveryFailed when nothing could be delivered
     */
    public function send(PhoneNumber $to, string $code, string $message): string;
}
