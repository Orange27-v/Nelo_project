<?php

declare(strict_types=1);

namespace App\Domain\Identity;

use App\Models\OtpChallenge;
use App\Models\User;
use App\Support\PhoneNumber;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

/**
 * Check a code and, if it is right, return the account it belongs to.
 *
 * On signup the account is created here — verified control of the number is
 * the first thing that exists, and everything after it (location, interests,
 * profile, consent) is filled in against an account that already has an id.
 * An abandoned funnel then leaves a resumable account rather than a pile of
 * half-finished state in the client.
 *
 * Note the shape: the transaction *returns* a failure rather than throwing
 * one. Throwing from inside would roll back the very counter that records the
 * failed attempt, so five wrong guesses would leave `attempts` at zero and the
 * lockout would never engage. Failures are raised after the commit.
 */
final class VerifyOtp
{
    public function __invoke(PhoneNumber $phone, string $code): User
    {
        $outcome = DB::transaction(function () use ($phone, $code) {
            $challenge = OtpChallenge::where('phone', (string) $phone)
                ->whereNull('consumed_at')
                ->lockForUpdate()
                ->latest('id')
                ->first();

            if ($challenge === null) {
                return ['failure' => OtpException::noChallenge()];
            }

            if ($challenge->isLocked()) {
                return ['failure' => OtpException::locked()];
            }

            if ($challenge->isExpired()) {
                return ['failure' => OtpException::expired()];
            }

            if (! Hash::check($code, $challenge->code_hash)) {
                $challenge->increment('attempts');

                $max = (int) config('nelo.otp.max_attempts');

                if ($challenge->attempts >= $max) {
                    $challenge->update(['locked_at' => now()]);

                    return ['failure' => OtpException::locked()];
                }

                return ['failure' => OtpException::invalidCode($max - $challenge->attempts)];
            }

            // Burned on success, so a code cannot be replayed even inside its
            // own lifetime.
            $challenge->update(['consumed_at' => now()]);

            $user = User::where('phone', (string) $phone)->first()
                ?? new User(['phone' => (string) $phone]);

            $user->phone_verified_at ??= now();
            $user->last_active_at = now();
            $user->save();

            return ['user' => $user];
        });

        if (isset($outcome['failure'])) {
            throw $outcome['failure'];
        }

        return $outcome['user'];
    }
}
