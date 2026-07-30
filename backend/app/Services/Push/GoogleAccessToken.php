<?php

declare(strict_types=1);

namespace App\Services\Push;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * A short-lived OAuth token for a Google service account.
 *
 * Written by hand rather than pulling in `google/apiclient`, which is a very
 * large dependency for one signed JWT exchange.
 *
 * The service account JSON is a credential: it is read from a path outside the
 * repository, never committed, and never logged. The token it buys lives an
 * hour and is cached for slightly less, so a burst of notifications makes one
 * round trip to Google rather than one per message.
 */
final class GoogleAccessToken
{
    private const ENDPOINT = 'https://oauth2.googleapis.com/token';

    /** Google issues these for an hour; refresh early so none expires in flight. */
    private const TTL = 3300;

    public function isConfigured(): bool
    {
        return $this->credentials() !== null;
    }

    public function get(string $scope): string
    {
        $credentials = $this->credentials()
            ?? throw new RuntimeException('No Google service account is configured.');

        return Cache::remember(
            'google.token.'.md5($credentials['client_email'].$scope),
            self::TTL,
            fn () => $this->mint($credentials, $scope),
        );
    }

    /**
     * @param  array{client_email: string, private_key: string}  $credentials
     */
    private function mint(array $credentials, string $scope): string
    {
        $now = time();

        $claims = [
            'iss' => $credentials['client_email'],
            'scope' => $scope,
            'aud' => self::ENDPOINT,
            'iat' => $now,
            'exp' => $now + 3600,
        ];

        $response = Http::asForm()
            ->timeout(10)
            ->post(self::ENDPOINT, [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $this->assertion($claims, $credentials['private_key']),
            ]);

        $token = $response->json('access_token');

        if (! $response->successful() || ! is_string($token)) {
            // Deliberately does not include the response body: a failed token
            // exchange can echo parts of the request back, and the request is
            // a signed assertion.
            throw new RuntimeException(
                'Google refused the service account assertion (HTTP '.$response->status().').'
            );
        }

        return $token;
    }

    /**
     * A signed JWT, RS256.
     *
     * @param  array<string, mixed>  $claims
     */
    private function assertion(array $claims, string $privateKey): string
    {
        $segments = [
            $this->base64url(json_encode(['alg' => 'RS256', 'typ' => 'JWT'], JSON_THROW_ON_ERROR)),
            $this->base64url(json_encode($claims, JSON_THROW_ON_ERROR)),
        ];

        $input = implode('.', $segments);

        $key = openssl_pkey_get_private($privateKey)
            ?: throw new RuntimeException('The service account private key could not be read.');

        openssl_sign($input, $signature, $key, OPENSSL_ALGO_SHA256);

        return $input.'.'.$this->base64url($signature);
    }

    /**
     * The credentials, or null when push is simply not set up here.
     *
     * Returning null rather than throwing is deliberate: local and CI
     * environments have no service account, and notifications must still be
     * written to the inbox there.
     *
     * @return array{client_email: string, private_key: string}|null
     */
    private function credentials(): ?array
    {
        $path = config('services.fcm.credentials');

        if (! is_string($path) || $path === '' || ! is_readable($path)) {
            return null;
        }

        $json = json_decode((string) file_get_contents($path), true);

        if (! is_array($json)
            || ! isset($json['client_email'], $json['private_key'])
            || ! is_string($json['client_email'])
            || ! is_string($json['private_key'])
        ) {
            return null;
        }

        return [
            'client_email' => $json['client_email'],
            'private_key' => $json['private_key'],
        ];
    }

    private function base64url(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
