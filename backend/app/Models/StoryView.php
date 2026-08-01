<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * One person saw one story, once — and how much of it they watched.
 *
 * `watched_seconds` is a high-water mark, not a running total: the app reports
 * cumulative progress so a dropped heartbeat costs nothing, and the server only
 * ever moves the number up.
 *
 * @property int $id
 * @property int $story_id
 * @property int $user_id
 * @property int $watched_seconds
 * @property Carbon|null $qualified_at
 * @property Carbon $viewed_at
 * @property-read Story $story
 * @property-read User $user
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryView newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryView newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryView query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryView whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryView whereStoryId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryView whereUserId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryView whereViewedAt($value)
 *
 * @mixin \Eloquent
 */
class StoryView extends Model
{
    public $timestamps = false;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'viewed_at' => 'datetime',
            'qualified_at' => 'datetime',
            'watched_seconds' => 'integer',
        ];
    }

    /** Whether this view has already been counted as watched enough. */
    public function hasQualified(): bool
    {
        return $this->qualified_at !== null;
    }

    /** @return BelongsTo<Story, $this> */
    public function story(): BelongsTo
    {
        return $this->belongsTo(Story::class);
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
