<?php

declare(strict_types=1);

namespace App\Models;

use App\Domain\Rewards\RewardStatus;
use App\Support\Money;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * What one qualified story view owes a viewer.
 *
 * Kept out of `rewards` on purpose. That table's unique index on
 * (user_id, business_id) is R5 — "one reward per business, ever" — and a viewer
 * is meant to be paid for many stories from the same business. Widening it to
 * fit these would dismantle the rule the sync product rests on.
 *
 * The lifecycle is otherwise the sync reward's: pending while it is open to
 * review, then cleared, with no way back.
 *
 * @property int $id
 * @property int $user_id
 * @property int $campaign_id
 * @property int $story_view_id
 * @property int $amount_kobo
 * @property int $platform_fee_kobo
 * @property RewardStatus $status
 * @property Carbon $clears_at
 * @property Carbon|null $cleared_at
 * @property-read StoryCampaign $campaign
 * @property-read User $user
 *
 * @mixin \Eloquent
 */
class StoryViewReward extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'status' => RewardStatus::class,
            'amount_kobo' => 'integer',
            'platform_fee_kobo' => 'integer',
            'clears_at' => 'datetime',
            'cleared_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<StoryCampaign, $this> */
    public function campaign(): BelongsTo
    {
        return $this->belongsTo(StoryCampaign::class, 'campaign_id');
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** @return BelongsTo<StoryView, $this> */
    public function view(): BelongsTo
    {
        return $this->belongsTo(StoryView::class, 'story_view_id');
    }

    public function amount(): Money
    {
        return Money::fromKobo($this->amount_kobo);
    }

    public function platformFee(): Money
    {
        return Money::fromKobo($this->platform_fee_kobo);
    }

    public function isPending(): bool
    {
        return $this->status === RewardStatus::Pending;
    }

    public function hasMatured(?Carbon $now = null): bool
    {
        return $this->isPending() && ! ($now ?? now())->lt($this->clears_at);
    }

    /** Everything the sweeper should be looking at. */
    public function scopeMatured(Builder $query, ?Carbon $now = null): Builder
    {
        return $query->where('status', RewardStatus::Pending)
            ->where('clears_at', '<=', $now ?? now());
    }
}
