<?php

declare(strict_types=1);

namespace App\Domain\Identity;

use App\Models\OtpChallenge;
use App\Models\User;
use App\Services\Messaging\OtpChannel;
use App\Support\PhoneNumber;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

/**
 * Issue a one-time code to a phone number.
 *
 * Reuses the live challenge for a number rather than creating one per press,
 * so the send counter and the attempt counter cannot be reset by simply
 * asking again — which is exactly what someone brute-forcing a code would do.
 */
final class RequestOtp
{
    public function __construct(private readonly OtpChannel $channel) {}

    public function __invoke(
        PhoneNumber $phone,
        string $purpose,
        ?string $ipAddress = null,
    ): OtpChallenge {
        $registered = User::where('phone', (string) $phone)->exists();

        // Said plainly, because the alternative is a customer stuck on a
        // screen that will never work. The app routes them to the other flow
        // with the number prefilled.
        if ($purpose === OtpChallenge::PURPOSE_SIGNUP && $registered) {
            throw OtpException::alreadyRegistered();
        }

        if ($purpose === OtpChallenge::PURPOSE_LOGIN && ! $registered) {
            throw OtpException::notRegistered();
        }

        $code = $this->code();

        $challenge = DB::transaction(function () use ($phone, $purpose, $ipAddress, $code) {
            $live = OtpChallenge::where('phone', (string) $phone)
                ->whereNull('consumed_at')
                ->where('expires_at', '>', now())
                ->lockForUpdate()
                ->latest('id')
                ->first();

            if ($live === null) {
                return OtpChallenge::create([
                    'phone' => (string) $phone,
                    'purpose' => $purpose,
                    'code_hash' => Hash::make($code),
                    'sends' => 1,
                    'attempts' => 0,
                    'last_sent_at' => now(),
                    'expires_at' => $this->expiry(),
                    'ip_address' => $ipAddress,
                ]);
            }

            if ($live->isLocked()) {
                throw OtpException::locked();
            }

            if (($remaining = $live->resendCooldownRemaining()) > 0) {
                throw OtpException::cooldown($remaining);
            }

            if ($live->sends >= (int) config('nelo.otp.max_sends_per_hour')) {
                throw OtpException::tooManySends();
            }

            // A resend replaces the code and clears the attempt count, but
            // carries the send count forward. Otherwise resending is a free
            // reset of the brute-force budget.
            $live->update([
                'code_hash' => Hash::make($code),
                'sends' => $live->sends + 1,
                'attempts' => 0,
                'last_sent_at' => now(),
                'expires_at' => $this->expiry(),
            ]);

            return $live;
        });

        // Outside the transaction: a message cannot be rolled back, so it
        // must not be sent for a challenge that was never committed.
        $delivered = $this->channel->send($phone, $code, $this->message($code));

        // Recorded for support: "I never got the code" is answerable only if
        // you know which channel carried it.
        $challenge->forceFill(['delivered_via' => $delivered])->save();

        return $challenge;
    }

    /**
     * `random_int` rather than `rand`: this code is the only thing standing
     * between a stranger and someone's wallet.
     */
    private function code(): string
    {
        $length = (int) config('nelo.otp.length');

        return str_pad(
            (string) random_int(0, (10 ** $length) - 1),
            $length,
            '0',
            STR_PAD_LEFT
        );
    }

    private function message(string $code): string
    {
        $minutes = (int) (config('nelo.otp.ttl_seconds') / 60);

        return "{$code} is your Nelo verification code. It expires in {$minutes} minutes. "
            .'Nelo will never ask you for it.';
    }

    private function expiry(): Carbon
    {
        return now()->addSeconds((int) config('nelo.otp.ttl_seconds'));
    }
}
