<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * The oldest build of the app still allowed to run, for one platform.
 *
 * Raising `min_build` stops every install below it at the door. That is a
 * blunt instrument and deliberately so — it exists for the case where a build
 * is wrong about something the server also holds, and where letting it keep
 * talking would be worse than stopping it.
 *
 * @property int $id
 * @property string $platform
 * @property bool $is_active
 * @property int $min_build
 * @property int|null $latest_build
 * @property string|null $latest_version
 * @property string|null $store_url
 * @property string|null $title
 * @property string|null $message
 *
 * @mixin \Eloquent
 */
class AppRequirement extends Model
{
    public const ANDROID = 'android';

    public const IOS = 'ios';

    /** The only platforms there is an app for. */
    public const PLATFORMS = [self::ANDROID, self::IOS];

    /**
     * Where an update is allowed to come from.
     *
     * `store_url` ends up as a button on a screen nobody can dismiss, set by
     * an administrator. If an admin account is ever taken, an arbitrary URL
     * there is a phishing page every customer is funnelled into with no way
     * out — so the field is constrained to the two places an app can actually
     * come from rather than accepting any valid URL.
     */
    public const STORE_HOSTS = ['play.google.com', 'apps.apple.com'];

    /** The stores' own schemes, which open the store app directly. */
    public const STORE_SCHEMES = ['market', 'itms-apps'];

    protected $fillable = [
        'platform',
        'is_active',
        'min_build',
        'latest_build',
        'latest_version',
        'store_url',
        'title',
        'message',
    ];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
            'min_build' => 'integer',
            'latest_build' => 'integer',
        ];
    }

    /**
     * What this platform requires right now.
     *
     * A platform nobody has configured gets a floor of zero, which blocks
     * nobody — the honest answer for a host where an administrator has never
     * touched this.
     */
    public static function forPlatform(string $platform): self
    {
        return static::query()->firstWhere('platform', $platform)
            ?? new self(['platform' => $platform, 'is_active' => true, 'min_build' => 0]);
    }

    /**
     * What the app should be told, with the switch applied.
     *
     * Switched off answers a floor of zero and no newest build — nothing is
     * blocked and nothing is suggested — while the configured numbers stay on
     * the row. An administrator can put the gate back without having to
     * remember what it was set to.
     *
     * @return array<string, mixed>
     */
    public function published(): array
    {
        return [
            'min_build' => $this->is_active ? $this->min_build : 0,
            'latest_build' => $this->is_active ? $this->latest_build : null,
            'latest_version' => $this->latest_version,
            'store_url' => $this->store_url,
            'title' => $this->title,
            'message' => $this->message,
        ];
    }

    /** Whether a URL is somewhere an app can honestly be updated from. */
    public static function isStoreUrl(?string $url): bool
    {
        if ($url === null || $url === '') {
            return false;
        }

        $parts = parse_url($url);

        if ($parts === false || ! isset($parts['scheme'])) {
            return false;
        }

        $scheme = strtolower($parts['scheme']);

        if (in_array($scheme, self::STORE_SCHEMES, true)) {
            return true;
        }

        // Anything on the web has to be HTTPS and one of the two stores. A
        // plain-HTTP store link is a downgrade waiting to be intercepted.
        return $scheme === 'https'
            && in_array(strtolower($parts['host'] ?? ''), self::STORE_HOSTS, true);
    }
}
