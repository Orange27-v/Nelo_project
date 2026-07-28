<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * @property int $id
 * @property int $story_id
 * @property int $user_id
 * @property string $emoji
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Story $story
 * @property-read User $user
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction whereEmoji($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction whereStoryId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|StoryReaction whereUserId($value)
 *
 * @mixin \Eloquent
 */
class StoryReaction extends Model
{
    protected $guarded = ['id'];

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
