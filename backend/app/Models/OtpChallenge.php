<?php

declare(strict_types=1);

namespace App\Models;

use Database\Factories\OtpChallengeFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * A pending phone verification.
 *
 * The code itself is never stored — only a hash — so a database leak cannot
 * be turned into account takeover.
 *
 * @property int $id
 * @property string $phone
 * @property string $purpose
 * @property string $code_hash
 * @property int $attempts
 * @property int $sends
 * @property Carbon $last_sent_at
 * @property Carbon $expires_at
 * @property Carbon|null $consumed_at
 * @property Carbon|null $locked_at
 * @property string|null $ip_address
 * @property string|null $delivered_via
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 *
 * @method static \Database\Factories\OtpChallengeFactory factory($count = null, $state = [])
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereAttempts($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereCodeHash($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereConsumedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereDeliveredVia($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereExpiresAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereIpAddress($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereLastSentAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereLockedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge wherePhone($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge wherePurpose($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereSends($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|OtpChallenge whereUpdatedAt($value)
 *
 * @mixin \Eloquent
 */
class OtpChallenge extends Model
{
    /** @use HasFactory<OtpChallengeFactory> */
    use HasFactory;

    public const PURPOSE_SIGNUP = 'signup';

    public const PURPOSE_LOGIN = 'login';

    protected $guarded = ['id'];

    protected $hidden = ['code_hash'];

    protected function casts(): array
    {
        return [
            'last_sent_at' => 'datetime',
            'expires_at' => 'datetime',
            'consumed_at' => 'datetime',
            'locked_at' => 'datetime',
        ];
    }

    public function isExpired(): bool
    {
        return $this->expires_at->isPast();
    }

    public function isConsumed(): bool
    {
        return $this->consumed_at !== null;
    }

    public function isLocked(): bool
    {
        return $this->locked_at !== null;
    }

    public function isUsable(): bool
    {
        return ! $this->isExpired() && ! $this->isConsumed() && ! $this->isLocked();
    }

    /** Seconds until another send is allowed, 0 when it already is. */
    public function resendCooldownRemaining(): int
    {
        $ready = $this->last_sent_at->addSeconds(
            (int) config('nelo.otp.resend_cooldown_seconds')
        );

        // Carbon returns a float here; the cooldown is whole seconds, and it
        // rounds up so a fraction of a second still counts as too soon.
        return max(0, (int) ceil(now()->diffInSeconds($ready, false)));
    }
}
