<?php

declare(strict_types=1);

namespace App\Domain\Payments;

use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * A withdrawal we will not process.
 *
 * These are OUR rules, not Paystack's. doc.md:2090 is explicit that the
 * gateway will happily process whatever it is handed, so every bound here
 * only exists because this class enforces it. The client checks the same
 * numbers for a decent error message; that check is a courtesy, not a control.
 */
final class PayoutException extends RuntimeException
{
    private function __construct(
        public readonly string $errorCode,
        string $message,
        public readonly int $status = 422,
    ) {
        parent::__construct($message);
    }

    public static function belowMinimum(Money $minimum): self
    {
        return new self(
            'below_minimum',
            "The smallest withdrawal is {$minimum->format()}.",
        );
    }

    public static function aboveMaximum(Money $maximum): self
    {
        return new self(
            'above_maximum',
            "The most you can withdraw at once is {$maximum->format()}.",
        );
    }

    public static function dailyLimitReached(Money $remaining): self
    {
        return new self(
            'daily_limit_reached',
            $remaining->isPositive()
                ? "You can withdraw {$remaining->format()} more today."
                : 'You have reached your withdrawal limit for today.',
            429,
        );
    }

    public static function accountNotPayable(): self
    {
        return new self(
            'account_not_payable',
            'Confirm your bank account before withdrawing to it.',
        );
    }

    public static function accountNotYours(): self
    {
        return new self('account_not_yours', 'That is not your account.', 403);
    }

    public static function alreadyInFlight(): self
    {
        return new self(
            'withdrawal_in_flight',
            'You already have a withdrawal being processed.',
            409,
        );
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'error' => $this->errorCode,
            'message' => $this->getMessage(),
        ], $this->status);
    }
}
