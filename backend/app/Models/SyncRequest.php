<?php

declare(strict_types=1);

namespace App\Models;

use Database\Factories\SyncRequestFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\MorphTo;
use Illuminate\Support\Carbon;

/**
 * An unanswered ask. Not a connection, and not money.
 *
 * @property int $id
 * @property int $business_id
 * @property int $user_id
 * @property string $initiator
 * @property bool $opens_reward
 * @property string $status
 * @property Carbon $requested_at
 * @property Carbon|null $responded_at
 * @property Carbon|null $expires_at
 * @property string|null $source_type
 * @property int|null $source_id
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Business $business
 * @property-read Model|\Eloquent|null $source
 * @property-read User $user
 *
 * @method static \Database\Factories\SyncRequestFactory factory($count = null, $state = [])
 * @method static Builder<static>|SyncRequest newModelQuery()
 * @method static Builder<static>|SyncRequest newQuery()
 * @method static Builder<static>|SyncRequest pending()
 * @method static Builder<static>|SyncRequest query()
 * @method static Builder<static>|SyncRequest whereBusinessId($value)
 * @method static Builder<static>|SyncRequest whereCreatedAt($value)
 * @method static Builder<static>|SyncRequest whereExpiresAt($value)
 * @method static Builder<static>|SyncRequest whereId($value)
 * @method static Builder<static>|SyncRequest whereInitiator($value)
 * @method static Builder<static>|SyncRequest whereOpensReward($value)
 * @method static Builder<static>|SyncRequest whereRequestedAt($value)
 * @method static Builder<static>|SyncRequest whereRespondedAt($value)
 * @method static Builder<static>|SyncRequest whereSourceId($value)
 * @method static Builder<static>|SyncRequest whereSourceType($value)
 * @method static Builder<static>|SyncRequest whereStatus($value)
 * @method static Builder<static>|SyncRequest whereUpdatedAt($value)
 * @method static Builder<static>|SyncRequest whereUserId($value)
 *
 * @mixin \Eloquent
 */
class SyncRequest extends Model
{
    /** @use HasFactory<SyncRequestFactory> */
    use HasFactory;

    public const PENDING = 'pending';

    public const ACCEPTED = 'accepted';

    public const DECLINED = 'declined';

    public const CANCELLED = 'cancelled';

    public const EXPIRED = 'expired';

    public const FROM_BUSINESS = 'business';

    public const FROM_CUSTOMER = 'customer';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'opens_reward' => 'boolean',
            'requested_at' => 'datetime',
            'responded_at' => 'datetime',
            'expires_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<Business, $this> */
    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** The story or screen it came from, when there was one. */
    public function source(): MorphTo
    {
        return $this->morphTo();
    }

    public function isPending(): bool
    {
        return $this->status === self::PENDING
            && ! $this->hasExpired();
    }

    public function hasExpired(): bool
    {
        return $this->expires_at !== null && $this->expires_at->isPast();
    }

    /** Whose turn it is to answer. */
    public function awaitsCustomer(): bool
    {
        return $this->initiator === self::FROM_BUSINESS;
    }

    public function scopePending(Builder $query): Builder
    {
        return $query->where('status', self::PENDING)
            ->where(fn (Builder $q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()));
    }
}
