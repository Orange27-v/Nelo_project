<?php

declare(strict_types=1);

use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Rewards\SweepMaturedRewards;
use App\Domain\Stories\ExpireStories;
use App\Domain\Stories\PurgeExpiredMedia;
use App\Domain\Stories\SettleFinishedCampaigns;
use App\Domain\Stories\SweepMaturedViewRewards;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schedule;

/*
|--------------------------------------------------------------------------
| Scheduled work
|--------------------------------------------------------------------------
*/

/*
 * Rewards mature against the wall clock, not against anyone opening the app.
 * Every five minutes is close enough that "cleared" and "5 days" agree to the
 * customer, and cheap enough that the query costs nothing at this size.
 *
 * withoutOverlapping matters: a slow sweep must not have a second one start
 * behind it and queue the same rewards again. The jobs are idempotent, but
 * duplicating work under load is how a backlog becomes an outage.
 */
Schedule::call(fn () => app(SweepMaturedRewards::class)())
    ->name('rewards:sweep')
    ->everyFiveMinutes()
    ->withoutOverlapping();

/*
 * The same sweep for story-view rewards. Separate from the sync one because
 * they are separate tables, and separate tables because widening the sync
 * reward's unique index to fit these would dismantle "one reward per business,
 * ever".
 *
 * Retiring elapsed campaigns and returning what they did not spend rides along
 * here rather than on its own schedule: a merchant whose campaign ended is
 * waiting on money, and there is no reason to make them wait longer than the
 * rewards do.
 */
Schedule::call(function () {
    app(SweepMaturedViewRewards::class)();

    $settle = app(SettleFinishedCampaigns::class);
    $settle->retireElapsed();
    $settle();
})
    ->name('story-views:sweep')
    ->everyFiveMinutes()
    ->withoutOverlapping();

/*
 * Storage is billed monthly forever, and nothing was ever deleting it — a
 * story that ran for one hour a year ago is still being paid for. Tolerable
 * for a sixty-second clip; not for ninety minutes of video.
 *
 * Nightly rather than often: nothing depends on it being timely, and it is a
 * long series of calls to Bunny.
 */
Schedule::call(fn () => app(PurgeExpiredMedia::class)())
    ->name('stories:purge')
    ->dailyAt('04:00')
    ->withoutOverlapping();

/*
 * Nightly, in the quiet hour. Reports drift; never repairs it.
 */
Schedule::call(function () {
    $report = app(ReconcileLedger::class)();

    if ($report->isSound()) {
        Log::info('Ledger reconciled', ['summary' => $report->summary()]);

        return;
    }

    // Loud on purpose. A ledger that does not sum to zero means money was
    // created or destroyed, and every hour it goes unnoticed is another hour
    // of transactions written on top of it.
    Log::critical('LEDGER DRIFT', [
        'summary' => $report->summary(),
        'drifted' => $report->drifted,
        'total_kobo' => $report->total->kobo,
    ]);
})->name('ledger:reconcile')->dailyAt('03:00');

/*
 * Stories run for an hour or a day, so the state has to be retired often
 * enough that a merchant looking at their own posts sees "ended" rather than
 * a story that quietly stopped appearing. The real expiry is enforced by the
 * signed URL, not by this.
 */
Schedule::call(fn () => app(ExpireStories::class)())
    ->name('stories:expire')
    ->everyMinute()
    ->withoutOverlapping();
