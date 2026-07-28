<?php

declare(strict_types=1);

namespace App\Services\Media;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

/**
 * Bunny Storage — story images, proxied through Laravel.
 *
 * Deliberately different from the video path, and the reason is a limitation
 * rather than a preference: Bunny Storage has no per-object presigned upload
 * the way S3 does, only a zone-wide password. Handing that to a mobile client
 * would give every install write access to the whole zone, so images go
 * through here instead.
 *
 * That is an acceptable trade only because story images are small. Video does
 * not get the same treatment — see BunnyStream.
 */
final class BunnyStorage
{
    public function __construct(
        private readonly string $zone,
        private readonly string $password,
        private readonly string $region,
    ) {}

    /** @return string the stored path, for signing later */
    public function put(UploadedFile $file, string $prefix): string
    {
        $path = sprintf(
            '/%s/%s.%s',
            trim($prefix, '/'),
            Str::uuid(),
            $file->getClientOriginalExtension() ?: 'jpg',
        );

        try {
            $response = Http::withHeaders([
                'AccessKey' => $this->password,
                'Content-Type' => 'application/octet-stream',
            ])
                ->timeout(60)
                ->withBody(file_get_contents($file->getRealPath()), 'application/octet-stream')
                ->put($this->endpoint().$path);
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }

        if ($response->failed()) {
            throw MediaException::rejected("Bunny Storage returned HTTP {$response->status()}");
        }

        return $path;
    }

    public function delete(string $path): void
    {
        try {
            Http::withHeaders(['AccessKey' => $this->password])
                ->delete($this->endpoint().$path);
        } catch (ConnectionException $e) {
            throw MediaException::unreachable($e->getMessage());
        }
    }

    private function endpoint(): string
    {
        // A regional zone gets a regional host; the default zone does not.
        $host = $this->region === '' ? 'storage.bunnycdn.com' : "{$this->region}.storage.bunnycdn.com";

        return "https://{$host}/{$this->zone}";
    }
}
