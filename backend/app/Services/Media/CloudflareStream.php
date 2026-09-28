<?php

declare(strict_types=1);

namespace App\Services\Media;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;

/**
 * Cloudflare Stream — direct creator uploads, video transcoding, and global edge delivery.
 *
 * Videos are uploaded directly from client devices via Cloudflare's Direct Creator Upload
 * protocol (TUS), avoiding server bandwidth and memory overhead. Cloudflare transcodes
 * the video into adaptive HLS/DASH and reports completion via webhook.
 */
final class CloudflareStream
{
    private const API = 'https://api.cloudflare.com/client/v4';

    public function __construct(
        private readonly string $accountId,
        private readonly string $apiToken,
        private readonly string $subdomain = 'videodelivery.net',
    ) {}

    /**
     * Reserves an upload intent with Cloudflare Direct Creator Upload.
     *
     * Returns a one-time TUS upload URL and the designated video UID.
     *
     * @return array{video_id: string, upload_url: string, expires_at: int}
     */
    public function createUploadIntent(
        string $title,
        int $maxDurationSeconds = 120,
        int $ttlSeconds = 900,
    ): array {
        $expiry = now()->addSeconds($ttlSeconds);

        $payload = [
            'maxDurationSeconds' => $maxDurationSeconds,
            'expiry' => $expiry->toIso8601String(),
            'meta' => [
                'name' => $title,
            ],
        ];

        $response = $this->post("/accounts/{$this->accountId}/stream/direct_upload", $payload);

        $uid = (string) ($response['result']['uid'] ?? '');
        $uploadUrl = (string) ($response['result']['uploadURL'] ?? '');

        if ($uid === '' || $uploadUrl === '') {
            throw MediaException::rejected('Cloudflare Stream did not return an upload URL or video UID.');
        }

        return [
            'video_id' => $uid,
            'upload_url' => $uploadUrl,
            'expires_at' => $expiry->getTimestamp(),
        ];
    }

    /**
     * Path to the HLS playlist manifest.
     */
    public function playbackPath(string $videoId): string
    {
        return "/{$videoId}/manifest/video.m3u8";
    }

    /**
     * Path to the default video thumbnail.
     */
    public function thumbnailPath(string $videoId): string
    {
        return "/{$videoId}/thumbnails/thumbnail.jpg";
    }

    /**
     * The Cloudflare delivery domain.
     */
    public function subdomain(): string
    {
        return $this->subdomain !== '' ? $this->subdomain : 'videodelivery.net';
    }

    /**
     * Fetches the video running time in seconds from Cloudflare Stream metadata.
     */
    public function durationSeconds(string $videoId): int
    {
        try {
            $response = Http::withToken($this->apiToken)
                ->acceptJson()
                ->timeout(20)
                ->get(self::API."/accounts/{$this->accountId}/stream/{$videoId}");
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }

        if ($response->failed()) {
            throw MediaException::rejected("Cloudflare Stream returned HTTP {$response->status()}");
        }

        $duration = (float) ($response->json('result.duration') ?? 0.0);

        return max(0, (int) ceil($duration));
    }

    /**
     * Purges the media from Cloudflare once the story is dead.
     */
    public function delete(string $videoId): void
    {
        try {
            Http::withToken($this->apiToken)
                ->delete(self::API."/accounts/{$this->accountId}/stream/{$videoId}");
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }
    }

    /**
     * @param array<string, mixed> $payload
     * @return array<string, mixed>
     */
    private function post(string $path, array $payload): array
    {
        try {
            $response = Http::withToken($this->apiToken)
                ->acceptJson()
                ->timeout(20)
                ->post(self::API.$path, $payload);
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }

        if ($response->failed()) {
            $message = (string) ($response->json('errors.0.message') ?? "HTTP {$response->status()}");
            throw MediaException::rejected("Cloudflare Stream returned: {$message}");
        }

        /** @var array<string, mixed> */
        return $response->json() ?? [];
    }
}
