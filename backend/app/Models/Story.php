<?php

declare(strict_types=1);

namespace App\Models;

use Database\Factories\StoryFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Carbon;

/**
 * A merchant's story: a reel or an image, alive for an hour or a day.
 *
 * @property int $id
 * @property int $business_id
 * @property string $kind
 * @property string|null $caption
 * @property string|null $bunny_video_id
 * @property string|null $storage_path
 * @property string|null $thumbnail_path
 * @property int $duration_seconds
 * @property string $status
 * @property string $moderation_status
 * @property string|null $moderation_note
 * @property Carbon|null $moderated_at
 * @property string $plan_tier
 * @property Carbon|null $published_at
 * @property Carbon|null $expires_at
 * @property Carbon|null $purged_at
 * @property Carbon|null $pinned_until
 * @property int $view_count
 * @property int $reaction_count
 * @property int $share_count
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Business $business
 * @property-read Collection<int, StoryReaction> $reactions
 * @property-read int|null $reactions_count
 * @property-read Collection<int, StoryView> $views
 * @property-read int|null $views_count
 *
 * @method static \Database\Factories\StoryFactory factory($count = null, $state = [])
 * @method static Builder<static>|Story live()
 * @method static Builder<static>|Story newModelQuery()
 * @method static Builder<static>|Story newQuery()
 * @method static Builder<static>|Story query()
 * @method static Builder<static>|Story whereBunnyVideoId($value)
 * @method static Builder<static>|Story whereBusinessId($value)
 * @method static Builder<static>|Story whereCaption($value)
 * @method static Builder<static>|Story whereCreatedAt($value)
 * @method static Builder<static>|Story whereDurationSeconds($value)
 * @method static Builder<static>|Story whereExpiresAt($value)
 * @method static Builder<static>|Story whereId($value)
 * @method static Builder<static>|Story whereKind($value)
 * @method static Builder<static>|Story whereModeratedAt($value)
 * @method static Builder<static>|Story whereModerationNote($value)
 * @method static Builder<static>|Story whereModerationStatus($value)
 * @method static Builder<static>|Story wherePinnedUntil($value)
 * @method static Builder<static>|Story wherePlanTier($value)
 * @method static Builder<static>|Story wherePublishedAt($value)
 * @method static Builder<static>|Story wherePurgedAt($value)
 * @method static Builder<static>|Story whereReactionCount($value)
 * @method static Builder<static>|Story whereShareCount($value)
 * @method static Builder<static>|Story whereStatus($value)
 * @method static Builder<static>|Story whereStoragePath($value)
 * @method static Builder<static>|Story whereThumbnailPath($value)
 * @method static Builder<static>|Story whereUpdatedAt($value)
 * @method static Builder<static>|Story whereViewCount($value)
 *
 * @mixin \Eloquent
 */
class Story extends Model
{
    /** @use HasFactory<StoryFactory> */
    use HasFactory;

    public const VIDEO = 'video';

    public const IMAGE = 'image';

    public const UPLOADING = 'uploading';

    public const PROCESSING = 'processing';

    public const READY = 'ready';

    public const EXPIRED = 'expired';

    public const REJECTED = 'rejected';

    public const MODERATION_PENDING = 'pending';

    public const MODERATION_APPROVED = 'approved';

    public const MODERATION_REJECTED = 'rejected';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'published_at' => 'datetime',
            'expires_at' => 'datetime',
            'purged_at' => 'datetime',
            'pinned_until' => 'datetime',
            'moderated_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<Business, $this> */
    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    /**
     * The budget behind this story, if it has one.
     *
     * Nullable by design: a story without a campaign is an ordinary post that
     * pays nobody, which is still supported.
     *
     * @return HasOne<StoryCampaign, $this>
     */
    public function campaign(): HasOne
    {
        return $this->hasOne(StoryCampaign::class);
    }

    /** @return HasMany<StoryView, $this> */
    public function views(): HasMany
    {
        return $this->hasMany(StoryView::class);
    }

    /** @return HasMany<StoryReaction, $this> */
    public function reactions(): HasMany
    {
        return $this->hasMany(StoryReaction::class);
    }

    public function hasExpired(): bool
    {
        return $this->expires_at !== null && $this->expires_at->isPast();
    }

    /** Watchable right now: encoded, approved, and still inside its window. */
    public function isPlayable(): bool
    {
        return $this->status === self::READY
            && $this->moderation_status === self::MODERATION_APPROVED
            && ! $this->hasExpired();
    }

    public function isPinned(): bool
    {
        return $this->pinned_until !== null && $this->pinned_until->isFuture();
    }

    /** How long this story runs, from the plan that paid for it. */
    public static function lifetimeFor(string $planTier): int
    {
        return (int) (config("nelo.stories.lifetimes.{$planTier}")
            ?? config('nelo.stories.lifetimes.free'));
    }

    /** Everything a customer may be shown. */
    public function scopeLive(Builder $query): Builder
    {
        return $query->where('status', self::READY)
            ->where('moderation_status', self::MODERATION_APPROVED)
            ->where('expires_at', '>', now());
    }
}
