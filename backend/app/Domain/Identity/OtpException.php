<?php

declare(strict_types=1);

namespace App\Domain\Identity;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * Everything that can go wrong on the way in, with the code the app branches
 * on. The message is shown to a customer, so it says what to do next rather
 * than what went wrong internally.
 */
final class OtpException extends RuntimeException
{
    private function __construct(
        public readonly string $errorCode,
        string $message,
        public readonly int $status = 422,
        public readonly array $meta = [],
    ) {
        parent::__construct($message);
    }

    public static function alreadyRegistered(): self
    {
        return new self(
            'phone_already_registered',
            'That number already has a Nelo account. Sign in instead.',
            409,
        );
    }

    public static function notRegistered(): self
    {
        return new self(
            'phone_not_registered',
            'No Nelo account uses that number yet. Create one to get started.',
            404,
        );
    }

    public static function cooldown(int $seconds): self
    {
        return new self(
            'resend_too_soon',
            "You can ask for another code in {$seconds} seconds.",
            429,
            ['retry_after' => $seconds],
        );
    }

    public static function tooManySends(): self
    {
        return new self(
            'too_many_sends',
            'Too many codes requested for this number. Try again later.',
            429,
        );
    }

    public static function locked(): self
    {
        return new self(
            'challenge_locked',
            'Too many incorrect codes. Request a new one in a little while.',
            423,
        );
    }

    public static function invalidCode(int $attemptsLeft): self
    {
        return new self(
            'invalid_code',
            'That code is not right.',
            422,
            ['attempts_left' => $attemptsLeft],
        );
    }

    public static function expired(): self
    {
        return new self(
            'code_expired',
            'That code has expired. Ask for a new one.',
            410,
        );
    }

    public static function noChallenge(): self
    {
        return new self(
            'no_challenge',
            'Ask for a code before entering one.',
            404,
        );
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'error' => $this->errorCode,
            'message' => $this->getMessage(),
            ...$this->meta,
        ], $this->status);
    }
}
