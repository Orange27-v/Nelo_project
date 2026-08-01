<?php

declare(strict_types=1);

namespace App\Services\Media;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;

/**
 * Bunny Stream — video, uploaded straight from the device.
 *
 * The upload does not pass through PHP. We create the video object, hand the
 * app a short-lived signature scoped to that one video, and the device uploads
 * over TUS. That matters twice over: a 40MB upload through a PHP worker ties
 * up a process for the length of a mobile upload, and on Nigerian mobile
 * networks that upload WILL be interrupted — TUS resumes, a POST does not.
 *
 * The signature is `SHA256(libraryId + apiKey + expiry + videoId)`, which is
 * Bunny's scheme. It authorises exactly one video for a few minutes and never
 * exposes the library key to the client.
 */
final class BunnyStream
{
    private const API = 'https://video.bunnycdn.com';

    private const TUS = 'https://video.bunnycdn.com/tusupload';

    public function __construct(
        private readonly string $libraryId,
        private readonly string $apiKey,
        private readonly string $cdnHostname,
    ) {}

    /** Reserve a video and return what the device needs to upload into it. */
    public function createUploadIntent(string $title, int $ttlSeconds = 900): array
    {
        $video = $this->post("/library/{$this->libraryId}/videos", ['title' => $title]);

        $videoId = $video['guid'] ?? throw MediaException::rejected(
            'Bunny did not return a video id.'
        );

        $expiry = now()->addSeconds($ttlSeconds)->getTimestamp();

        return [
            'video_id' => $videoId,
            'library_id' => $this->libraryId,
            'tus_endpoint' => self::TUS,
            // Scoped to this video and this window. Useless for anything else.
            'signature' => hash('sha256', $this->libraryId.$this->apiKey.$expiry.$videoId),
            'expires_at' => $expiry,
        ];
    }

    /** Where the HLS manifest lives, before signing. */
    public function playbackPath(string $videoId): string
    {
        return "/{$videoId}/playlist.m3u8";
    }

    public function thumbnailPath(string $videoId): string
    {
        return "/{$videoId}/thumbnail.jpg";
    }

    public function cdnHostname(): string
    {
        return $this->cdnHostname;
    }

    /**
     * How long the encoded video actually runs, in seconds.
     *
     * Asked of Bunny rather than taken from the upload, because this number
     * decides how long somebody has to watch before they are paid — and the
     * device that uploaded the file is the last thing that should get a say in
     * that. Bunny reports `length` once encoding has finished; zero means it
     * has not, and the caller keeps what it had.
     */
    public function durationSeconds(string $videoId): int
    {
        try {
            $response = Http::withHeaders(['AccessKey' => $this->apiKey])
                ->acceptJson()
                ->timeout(20)
                ->get(self::API."/library/{$this->libraryId}/videos/{$videoId}");
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }

        if ($response->failed()) {
            throw MediaException::rejected("Bunny Stream returned HTTP {$response->status()}");
        }

        return max(0, (int) ($response->json('length') ?? 0));
    }

    /**
     * Remove the media once the story is long dead.
     *
     * Storage is billed monthly forever; a free-tier story that ran for one
     * hour should not still be costing money a year later.
     */
    public function delete(string $videoId): void
    {
        try {
            Http::withHeaders(['AccessKey' => $this->apiKey])
                ->delete(self::API."/library/{$this->libraryId}/videos/{$videoId}");
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }
    }

    private function post(string $path, array $payload): array
    {
        try {
            $response = Http::withHeaders(['AccessKey' => $this->apiKey])
                ->acceptJson()
                ->timeout(20)
                ->post(self::API.$path, $payload);
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }

        if ($response->failed()) {
            throw MediaException::rejected("Bunny Stream returned HTTP {$response->status()}");
        }

        return $response->json() ?? [];
    }
}
