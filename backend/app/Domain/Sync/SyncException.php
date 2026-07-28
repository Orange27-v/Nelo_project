<?php

declare(strict_types=1);

namespace App\Domain\Sync;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * Everything that can stop a sync, with the code the app branches on.
 */
final class SyncException extends RuntimeException
{
    private function __construct(
        public readonly string $errorCode,
        string $message,
        public readonly int $status = 422,
    ) {
        parent::__construct($message);
    }

    public static function notPending(): self
    {
        return new self(
            'request_not_pending',
            'That request has already been answered.',
            409,
        );
    }

    public static function alreadyAnswered(): self
    {
        return new self(
            'request_already_answered',
            'You have already asked this customer, and they answered.',
            409,
        );
    }

    public static function alreadyConnected(): self
    {
        return new self(
            'already_connected',
            'You are already synced with them.',
            409,
        );
    }

    /**
     * The consent boundary, refused. Deliberately vague about *why* — telling
     * a merchant which categories a customer chose would leak the preference
     * the boundary exists to protect.
     */
    public static function outsideChosenCategories(): self
    {
        return new self(
            'outside_chosen_categories',
            'This customer has not opted into your category.',
            403,
        );
    }

    public static function notReachable(): self
    {
        return new self(
            'customer_not_reachable',
            'This customer is not accepting sync requests.',
            403,
        );
    }

    public static function businessSuspended(): self
    {
        return new self(
            'business_suspended',
            'This business account is suspended.',
            403,
        );
    }

    public static function notYours(): self
    {
        return new self('not_yours', 'That is not yours to answer.', 403);
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'error' => $this->errorCode,
            'message' => $this->getMessage(),
        ], $this->status);
    }
}
