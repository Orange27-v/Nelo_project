<?php

declare(strict_types=1);

namespace App\Services\Payments;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * Paystack said no, or did not answer.
 *
 * Rendered as 502: the fault is upstream, and the honest thing to tell a
 * customer is that we could not reach the bank — not that something broke.
 */
final class PaystackException extends RuntimeException
{
    private function __construct(
        string $message,
        public readonly int $upstreamStatus = 0,
        public readonly array $body = [],
    ) {
        parent::__construct($message);
    }

    public static function rejected(string $message, int $status, array $body = []): self
    {
        return new self("Paystack rejected the request: {$message}", $status, $body);
    }

    public static function unreachable(string $reason): self
    {
        return new self("Paystack could not be reached: {$reason}");
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'error' => 'payment_provider_error',
            'message' => 'We could not reach the payment provider. Please try again shortly.',
        ], 502);
    }
}
