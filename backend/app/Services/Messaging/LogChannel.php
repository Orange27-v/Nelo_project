<?php

declare(strict_types=1);

namespace App\Services\Messaging;

use App\Support\PhoneNumber;
use Illuminate\Support\Facades\Log;

/**
 * Writes the code to the log instead of spending money on it.
 *
 * The default everywhere except production. During local development the OTP
 * is read out of `storage/logs/laravel.log`, which is why the code is logged
 * in full — never bind this in production.
 */
final class LogChannel implements OtpChannel
{
    public function send(PhoneNumber $to, string $code, string $message): string
    {
        Log::info('OTP (not sent — log channel)', [
            'to' => (string) $to,
            'code' => $code,
            'message' => $message,
        ]);

        return 'log';
    }
}
