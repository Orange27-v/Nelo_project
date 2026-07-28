<?php

declare(strict_types=1);

namespace App\Services\Media;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

final class MediaException extends RuntimeException
{
    private function __construct(
        public readonly string $errorCode,
        string $message,
        public readonly int $status = 502,
    ) {
        parent::__construct($message);
    }

    public static function rejected(string $reason): self
    {
        return new self('media_provider_error', $reason);
    }

    public static function unreachable(string $reason): self
    {
        return new self('media_provider_error', "Bunny could not be reached: {$reason}");
    }

    /** Asked to sign a URL for something that is over. */
    public static function expired(): self
    {
        return new self('story_expired', 'That story has ended.', 410);
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'error' => $this->errorCode,
            'message' => $this->errorCode === 'story_expired'
                ? $this->getMessage()
                : 'We could not reach the media service. Please try again shortly.',
        ], $this->status);
    }
}
