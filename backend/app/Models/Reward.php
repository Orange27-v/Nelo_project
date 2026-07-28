<?php

declare(strict_types=1);

namespace App\Models;

use App\Domain\Rewards\ConnectionBreak;
use App\Domain\Rewards\RewardStatus;
use App\Support\Money;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * A reward owed for one connection that holds.
 *
 * The reward is for participation that lasts, not for handing over a contact:
 * it clears only if the window elapses with the connection still standing.
 * The window is a condition, not a payment delay — see relationship_rules.md.
 *
 * @property int $id
 * @property int $connection_id
 * @property int $user_id
 * @property int $business_id
 * @property int $amount_kobo
 * @property int $sync_price_kobo
 * @property RewardStatus $status
 * @property Carbon $synced_at
 * @property Carbon $clears_at
 * @property Carbon|null $cleared_at
 * @property Carbon|null $forfeited_at
 * @property ConnectionBreak|null $forfeit_reason
 * @property string|null $hold_transaction_id
 * @property string|null $settlement_transaction_id
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Business $business
 * @property-read Connection $connection
 * @property-read User $user
 *
 * @method static Builder<static>|Reward matured(?\Illuminate\Support\Carbon $now = null)
 * @method static Builder<static>|Reward newModelQuery()
 * @method static Builder<static>|Reward newQuery()
 * @method static Builder<static>|Reward query()
 * @method static Builder<static>|Reward whereAmountKobo($value)
 * @method static Builder<static>|Reward whereBusinessId($value)
 * @method static Builder<static>|Reward whereClearedAt($value)
 * @method static Builder<static>|Reward whereClearsAt($value)
 * @method static Builder<static>|Reward whereConnectionId($value)
 * @method static Builder<static>|Reward whereCreatedAt($value)
 * @method static Builder<static>|Reward whereForfeitReason($value)
 * @method static Builder<static>|Reward whereForfeitedAt($value)
 * @method static Builder<static>|Reward whereHoldTransactionId($value)
 * @method static Builder<static>|Reward whereId($value)
 * @method static Builder<static>|Reward whereSettlementTransactionId($value)
 * @method static Builder<static>|Reward whereStatus($value)
 * @method static Builder<static>|Reward whereSyncPriceKobo($value)
 * @method static Builder<static>|Reward whereSyncedAt($value)
 * @method static Builder<static>|Reward whereUpdatedAt($value)
 * @method static Builder<static>|Reward whereUserId($value)
 *
 * @mixin \Eloquent
 */
class Reward extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'status' => RewardStatus::class,
            'forfeit_reason' => ConnectionBreak::class,
            'synced_at' => 'datetime',
            'clears_at' => 'datetime',
            'cleared_at' => 'datetime',
            'forfeited_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<Connection, $this> */
    public function connection(): BelongsTo
    {
        return $this->belongsTo(Connection::class);
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** @return BelongsTo<Business, $this> */
    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    /** What the customer receives. */
    public function amount(): Money
    {
        return Money::fromKobo($this->amount_kobo);
    }

    /** What the business is charged: the reward plus the platform's share. */
    public function syncPrice(): Money
    {
        return Money::fromKobo($this->sync_price_kobo);
    }

    public function platformFee(): Money
    {
        return $this->syncPrice()->minus($this->amount());
    }

    public function isPending(): bool
    {
        return $this->status === RewardStatus::Pending;
    }

    /** The window has elapsed and nothing broke it, so this is ready. */
    public function hasMatured(?Carbon $now = null): bool
    {
        return $this->isPending() && ! ($now ?? now())->lt($this->clears_at);
    }

    /** Whole days left in the window, floored at zero — for the wallet card. */
    public function daysRemaining(?Carbon $now = null): int
    {
        $left = ($now ?? now())->diffInDays($this->clears_at, false);

        return max(0, (int) ceil($left));
    }

    /** Everything the sweeper should be looking at. */
    public function scopeMatured(Builder $query, ?Carbon $now = null): Builder
    {
        return $query->where('status', RewardStatus::Pending)
            ->where('clears_at', '<=', $now ?? now());
    }
}
