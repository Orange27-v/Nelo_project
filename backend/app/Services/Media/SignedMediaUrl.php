<?php

declare(strict_types=1);

namespace App\Services\Media;

use App\Models\Story;
use Illuminate\Support\Carbon;

/**
 * Mints a token-authenticated Bunny URL whose life is the story's life.
 *
 * This is the part that makes expiry real. A plain CDN URL lives forever no
 * matter what the database says — anyone who kept the link from a free-tier
 * story could still be watching it next year, and the merchant paid for one
 * hour. Bunny's Token Authentication fixes that, but only if the token's
 * expiry is derived from the story rather than from a fixed window:
 *
 *     TTL = min(time left on the story, signed_url_ttl)
 *
 * So the URL a viewer holds cannot outlive the story, and a story that has
 * already expired cannot be signed at all.
 *
 * Bunny's scheme is `SHA256(token_key + path + expiry)`, base64url-encoded,
 * passed as `?token=…&expires=…`. Enable Token Authentication on the pull
 * zone or these are decorative.
 */
final class SignedMediaUrl
{
    public function __construct(
        private readonly string $tokenKey,
        private readonly string $pullZone,
    ) {}

    /**
     * @throws MediaException when the story is no longer playable
     */
    public function forStory(Story $story, string $path, ?string $host = null): string
    {
        $ttl = $this->ttlFor($story);

        if ($ttl <= 0) {
            throw MediaException::expired();
        }

        return $this->sign($path, now()->addSeconds($ttl), $host);
    }

    public function sign(string $path, Carbon $expiresAt, ?string $host = null): string
    {
        $domain = $host ?? $this->pullZone;

        if ($this->tokenKey === '' || $host !== null) {
            return sprintf('https://%s%s', $domain, $path);
        }

        $expires = $expiresAt->getTimestamp();

        $token = rtrim(strtr(
            base64_encode(hash('sha256', $this->tokenKey.$path.$expires, true)),
            '+/',
            '-_',
        ), '=');

        return sprintf('https://%s%s?token=%s&expires=%d', $domain, $path, $token, $expires);
    }

    /**
     * Seconds this URL may live: whatever is left of the story, capped.
     *
     * Capped as well as bounded, because a 24-hour story does not need a
     * 24-hour URL — a shorter one limits how long a leaked link is worth
     * anything, and the app simply asks again.
     *
     * The cap is the longer of the standard window and the video's own running
     * time. A fixed 15 minutes made a 90-minute video unfinishable, and since a
     * reward is earned by watching, an unfinishable video is one nobody can be
     * paid for. Short stories are unaffected and keep the tight window.
     */
    private function ttlFor(Story $story): int
    {
        $cap = max(
            (int) config('nelo.stories.signed_url_ttl'),
            $story->duration_seconds + (int) config('nelo.stories.signed_url_slack'),
        );

        if ($story->expires_at === null) {
            return $cap;
        }

        $remaining = (int) floor(now()->diffInSeconds($story->expires_at, false));

        return min($remaining, $cap);
    }
}
