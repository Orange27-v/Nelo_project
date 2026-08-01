<?php

declare(strict_types=1);

namespace App\Models;

use App\Support\Money;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * The budget behind one story.
 *
 * A story with no campaign is an ordinary post that pays nobody. A story with
 * one pays every qualified viewer out of money the merchant has already put
 * beyond their own reach, until it runs out.
 *
 * @property int $id
 * @property int $business_id
 * @property int $story_id
 * @property int $budget_kobo
 * @property int $spent_kobo
 * @property int|null $daily_budget_kobo
 * @property int $reward_kobo
 * @property int $platform_fee_kobo
 * @property string $status
 * @property Carbon|null $starts_at
 * @property Carbon|null $ends_at
 * @property Carbon|null $settled_at
 * @property-read Business $business
 * @property-read Story $story
 *
 * @mixin \Eloquent
 */
class StoryCampaign extends Model
{
    public const DRAFT = 'draft';

    public const ACTIVE = 'active';

    public const PAUSED = 'paused';

    /** The budget is gone. Distinct from `ended`, which is the clock. */
    public const EXHAUSTED = 'exhausted';

    public const ENDED = 'ended';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'budget_kobo' => 'integer',
            'spent_kobo' => 'integer',
            'daily_budget_kobo' => 'integer',
            'reward_kobo' => 'integer',
            'platform_fee_kobo' => 'integer',
            'starts_at' => 'datetime',
            'ends_at' => 'datetime',
            'settled_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<Business, $this> */
    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    /** @return BelongsTo<Story, $this> */
    public function story(): BelongsTo
    {
        return $this->belongsTo(Story::class);
    }

    /** @return HasMany<StoryViewReward, $this> */
    public function viewRewards(): HasMany
    {
        return $this->hasMany(StoryViewReward::class, 'campaign_id');
    }

    public function budget(): Money
    {
        return Money::fromKobo($this->budget_kobo);
    }

    public function spent(): Money
    {
        return Money::fromKobo($this->spent_kobo);
    }

    public function remaining(): Money
    {
        return Money::fromKobo(max(0, $this->budget_kobo - $this->spent_kobo));
    }

    public function reward(): Money
    {
        return Money::fromKobo($this->reward_kobo);
    }

    public function platformFee(): Money
    {
        return Money::fromKobo($this->platform_fee_kobo);
    }

    /**
     * What one qualified view costs this campaign.
     *
     * Always the sum of the two snapshotted parts, never a third stored number
     * that could disagree with them.
     */
    public function charge(): Money
    {
        return $this->reward()->plus($this->platformFee());
    }

    /** Whether the money left covers one more view. */
    public function canAfford(): bool
    {
        return $this->remaining()->kobo >= $this->charge()->kobo;
    }

    /**
     * Whether this campaign should be paying for views right now.
     *
     * Deliberately not `status === ACTIVE` alone: a campaign whose end date has
     * passed is finished whether or not the sweeper has relabelled it yet.
     */
    public function isRunning(?Carbon $now = null): bool
    {
        $now ??= now();

        return $this->status === self::ACTIVE
            && ($this->starts_at === null || ! $now->lt($this->starts_at))
            && ($this->ends_at === null || ! $now->gte($this->ends_at))
            && $this->canAfford();
    }

    /** Campaigns able to pay for a view, for the feed and the charge path. */
    public function scopePayable(Builder $query, ?Carbon $now = null): Builder
    {
        $now ??= now();

        return $query->where('status', self::ACTIVE)
            ->whereColumn('spent_kobo', '<', 'budget_kobo')
            ->where(fn (Builder $q) => $q->whereNull('starts_at')->orWhere('starts_at', '<=', $now))
            ->where(fn (Builder $q) => $q->whereNull('ends_at')->orWhere('ends_at', '>', $now));
    }
}
