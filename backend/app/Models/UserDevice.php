<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * Tracks physical device identities for anti-fraud and multi-account protection.
 *
 * @property int $id
 * @property int $user_id
 * @property string $device_fingerprint
 * @property string $platform
 * @property string|null $device_model
 * @property bool $is_physical
 * @property bool $is_banned
 * @property Carbon $first_seen_at
 * @property Carbon $last_active_at
 * @property Carbon|null $last_claimed_at
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read User $user
 *
 * @mixin \Eloquent
 */
class UserDevice extends Model
{
    use HasFactory;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'is_physical' => 'boolean',
            'is_banned' => 'boolean',
            'first_seen_at' => 'datetime',
            'last_active_at' => 'datetime',
            'last_claimed_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Checks if a device fingerprint is associated with other accounts claiming rewards.
     *
     * A device can only be bound to one active rewarded account within the cooldown window (14 days).
     */
    public static function hasOtherActiveAccount(string $fingerprint, int $currentUserId, int $cooldownDays = 14): bool
    {
        return static::where('device_fingerprint', $fingerprint)
            ->where('user_id', '!=', $currentUserId)
            ->where(function ($query) use ($cooldownDays) {
                $query->where('last_claimed_at', '>=', now()->subDays($cooldownDays))
                    ->orWhere('last_active_at', '>=', now()->subDays($cooldownDays));
            })
            ->exists();
    }
}
