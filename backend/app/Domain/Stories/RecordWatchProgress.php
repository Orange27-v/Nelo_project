<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;
use App\Models\StoryView;
use App\Models\User;
use App\Models\ViewRate;
use Illuminate\Support\Facades\DB;

/**
 * How much of a story somebody has watched.
 *
 * The app reports a cumulative total every few seconds. Deltas would be lighter
 * on the wire and wrong: a heartbeat lost on a Nigerian mobile network would
 * silently cost the viewer the watch time it carried, and this number decides
 * whether they get paid.
 *
 * What the client says is never taken at face value. The reported figure is
 * clamped twice — a viewer cannot have watched more of a story than the story
 * contains, and cannot have watched more seconds than have elapsed since they
 * opened it. Both are cheap, and both close the obvious lie of a client posting
 * a large number the instant a story opens.
 *
 * This is not a claim that watch time is trustworthy. A patient forgery that
 * reports plausible progress in real time is indistinguishable from a viewer
 * who left the phone on the sofa. The durable answer is Bunny's own play
 * analytics; these clamps raise the cost of the lazy version.
 */
final class RecordWatchProgress
{
    /**
     * A few seconds of slack on the elapsed-time check.
     *
     * Clocks disagree and a heartbeat spends time in flight. Without this the
     * honest client that reports "10 seconds" 9.8 seconds in gets clipped.
     */
    private const CLOCK_SLACK_SECONDS = 5;

    public function __construct(private readonly ChargeQualifiedView $charge) {}

    public function __invoke(Story $story, User $user, int $reportedSeconds): StoryView
    {
        $rate = ViewRate::current();

        $outcome = DB::transaction(function () use ($story, $user, $reportedSeconds, $rate) {
            /*
             * Locked because heartbeats overlap. Two in flight at once must not
             * both decide this is the moment the view qualified.
             */
            $view = StoryView::where('story_id', $story->id)
                ->where('user_id', $user->id)
                ->lockForUpdate()
                ->first();

            if ($view === null) {
                // Opening the story is what creates the row. A heartbeat for a
                // story never opened is a client bug or a forgery; either way
                // there is nothing to credit.
                $view = StoryView::create([
                    'story_id' => $story->id,
                    'user_id' => $user->id,
                    'viewed_at' => now(),
                    'watched_seconds' => 0,
                ]);
            }

            $watched = $this->credible($view, $story, $reportedSeconds);

            $attributes = ['watched_seconds' => $watched];
            $justQualified = ! $view->hasQualified()
                && $watched >= $rate->qualifyingSeconds($story->duration_seconds);

            if ($justQualified) {
                $attributes['qualified_at'] = now();
            }

            $view->forceFill($attributes)->save();

            return [$view, $justQualified];
        });

        [$view, $justQualified] = $outcome;

        /*
         * Charged outside the transaction above, and only on the heartbeat that
         * tipped it over.
         *
         * Separate because the two are answering different questions: this view
         * was watched enough, which stays true regardless, and this view is
         * owed money, which depends on a budget that may have just run out. A
         * campaign with nothing left leaves the qualification standing and
         * simply pays nobody.
         */
        if ($justQualified) {
            ($this->charge)($view);
        }

        return $view;
    }

    /**
     * The largest watch time this report could honestly represent.
     *
     * Only ever moves up: a smaller number means playback restarted, which is
     * not a reason to take watch time away.
     */
    private function credible(StoryView $view, Story $story, int $reported): int
    {
        $elapsed = (int) floor($view->viewed_at->diffInSeconds(now())) + self::CLOCK_SLACK_SECONDS;

        $ceiling = min(
            max($story->duration_seconds, 0),
            max($elapsed, 0),
        );

        return max($view->watched_seconds, min(max($reported, 0), $ceiling));
    }
}
