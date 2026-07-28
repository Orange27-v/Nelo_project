<?php

declare(strict_types=1);

use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Rewards\SweepMaturedRewards;
use App\Domain\Stories\ExpireStories;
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
