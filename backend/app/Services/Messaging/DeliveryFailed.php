<?php

declare(strict_types=1);

namespace App\Services\Messaging;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * Nothing could be delivered on any channel.
 *
 * Rendered as a 502 rather than a 500: the fault is upstream, and the answer
 * for the customer is to try again rather than to report a bug.
 */
final class DeliveryFailed extends RuntimeException
{
    /** @param array<string, string> $attempts channel => reason it failed */
    public function __construct(public readonly array $attempts)
    {
        $summary = collect($attempts)
            ->map(fn (string $reason, string $channel) => "{$channel}: {$reason}")
            ->implode('; ');

        parent::__construct("No channel could deliver the code — {$summary}");
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'error' => 'delivery_failed',
            'message' => 'We could not send your code right now. Please try again.',
        ], 502);
    }
}
