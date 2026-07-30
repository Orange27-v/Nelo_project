<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * Where to push, for one device.
 *
 * One row per device rather than one token per account: people have a phone
 * and a tablet, and replacing the token on every sign-in would silence
 * whichever device they used second.
 *
 * @property int $id
 * @property int $user_id
 * @property string $token
 * @property string $platform
 * @property string|null $device_name
 * @property int $failure_count
 * @property Carbon|null $last_used_at
 * @property-read User $user
 *
 * @mixin \Eloquent
 */
class PushToken extends Model
{
    public const ANDROID = 'android';

    public const IOS = 'ios';

    /**
     * How many consecutive failures before a token is dropped.
     *
     * FCM answers `UNREGISTERED` the moment a token is genuinely dead, and
     * that retires it immediately. This counter is for the softer failures —
     * a transient 5xx, a timeout — where retrying is right up to a point and
     * then becomes noise.
     */
    public const MAX_FAILURES = 5;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'failure_count' => 'integer',
            'last_used_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function isExhausted(): bool
    {
        return $this->failure_count >= self::MAX_FAILURES;
    }
}
