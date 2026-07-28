<?php

declare(strict_types=1);

namespace App\Domain\Compliance;

use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * An erasure we cannot honour yet.
 *
 * Refusing is itself regulated: the reason has to be given, and it has to be
 * one that resolves. Both of these do — withdraw the balance, or wait for the
 * transfer to land.
 */
final class ErasureRefused extends RuntimeException
{
    private function __construct(
        public readonly string $errorCode,
        string $message,
    ) {
        parent::__construct($message);
    }

    public static function balanceRemaining(Money $balance): self
    {
        return new self(
            'balance_remaining',
            "Withdraw your {$balance->format()} before closing the account — "
            .'we cannot delete an account still holding money.',
        );
    }

    public static function payoutInFlight(): self
    {
        return new self(
            'payout_in_flight',
            'A withdrawal is still being processed. Try again once it lands.',
        );
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'error' => $this->errorCode,
            'message' => $this->getMessage(),
        ], 409);
    }
}
