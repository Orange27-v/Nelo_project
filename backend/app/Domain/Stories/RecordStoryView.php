<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;
use App\Models\StoryView;
use App\Models\User;
use Illuminate\Database\QueryException;

/**
 * One person, one view.
 *
 * A merchant paying for reach needs to know how many people saw it, not how
 * many times somebody's scroll bounced past. The unique index does the work;
 * the counter is only incremented when the insert actually happened.
 */
final class RecordStoryView
{
    public function __invoke(Story $story, User $user): bool
    {
        try {
            StoryView::create([
                'story_id' => $story->id,
                'user_id' => $user->id,
                'viewed_at' => now(),
            ]);
        } catch (QueryException $e) {
            if ($e->getCode() === '23000') {
                return false;
            }

            throw $e;
        }

        $story->increment('view_count');

        return true;
    }
}
