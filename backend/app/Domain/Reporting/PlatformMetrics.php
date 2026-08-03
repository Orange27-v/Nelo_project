<?php

declare(strict_types=1);

namespace App\Domain\Reporting;

use App\Domain\Ledger\AccountKind;
use App\Domain\Rewards\RewardStatus;
use App\Models\Business;
use App\Models\Connection;
use App\Models\ConnectionFlag;
use App\Models\DataRequest;
use App\Models\LedgerAccount;
use App\Models\Payout;
use App\Models\Reward;
use App\Models\Story;
use App\Models\StoryView;
use App\Models\StoryViewReward;
use App\Models\TopUp;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * The platform, counted.
 *
 * Modelled on Business\InsightsController, including its rule: every figure
 * here is counted from a table, and where the data does not exist the answer
 * is zero or an empty list rather than a plausible one. An administrator
 * deciding to suspend an account or move a rate on the strength of an invented
 * number is the worst thing this screen could cause.
 *
 * Money is read from the ledger's cached balances rather than re-summed from
 * entries. ReconcileLedger already checks those two against each other nightly
 * and answers 409 when they disagree, so the dashboard shows the fast number
 * and shows the reconciliation state next to it.
 */
final class PlatformMetrics
{
    /** Windows the dashboard may ask for. Anything else falls back to 30. */
    public const PERIODS = [7, 30, 90];

    /** @return array<string, mixed> */
    public function __invoke(int $days = 30): array
    {
        $days = in_array($days, self::PERIODS, true) ? $days : 30;

        $since = now()->subDays($days);

        // The window before this one, same length, so a delta compares like
        // with like rather than against a month whatever the window.
        $previousSince = (clone $since)->subDays($days);

        return [
            'period_days' => $days,
            'money' => $this->money(),
            'growth' => $this->growth($since, $previousSince),
            'series' => $this->series($since, $days),
            'rewards' => $this->rewards(),
            'stories' => $this->stories($since),
            'queues' => $this->queues(),
        ];
    }

    /**
     * A row per day across the window, for the dashboard's chart.
     *
     * Bucketed in PHP rather than with a database DATE() expression, for the
     * same reason InsightsController buckets its hours that way: the app runs
     * on MySQL and the tests on SQLite, and the two disagree about date
     * functions. Fetching timestamps and grouping them here behaves the same
     * on both.
     *
     * Every day in the window is present, including the ones where nothing
     * happened. A chart that silently omits empty days draws a straight line
     * between the two sides of a quiet week and makes it look like activity.
     *
     * @return list<array{date: string, signups: int, connections: int, cleared_kobo: int}>
     */
    private function series(Carbon $since, int $days): array
    {
        $from = $since->copy()->startOfDay();

        $bucket = function (string $model, string $column, ?string $sum = null) use ($from): array {
            $rows = $model::query()
                ->where($column, '>=', $from)
                ->get([$column, ...($sum ? [$sum] : [])]);

            $totals = [];

            foreach ($rows as $row) {
                $day = $row->{$column}?->toDateString();

                if ($day === null) {
                    continue;
                }

                $totals[$day] = ($totals[$day] ?? 0) + ($sum ? (int) $row->{$sum} : 1);
            }

            return $totals;
        };

        $signups = $bucket(User::class, 'created_at');
        $connections = $bucket(Connection::class, 'synced_at');
        $cleared = $bucket(Reward::class, 'cleared_at', 'amount_kobo');

        $series = [];

        for ($offset = 0; $offset <= $days; $offset++) {
            $day = $from->copy()->addDays($offset);

            if ($day->isFuture() && ! $day->isToday()) {
                break;
            }

            $key = $day->toDateString();

            $series[] = [
                'date' => $key,
                'signups' => $signups[$key] ?? 0,
                'connections' => $connections[$key] ?? 0,
                'cleared_kobo' => $cleared[$key] ?? 0,
            ];
        }

        return $series;
    }

    /**
     * Where the money is right now.
     *
     * These are balances, not window figures — "how much do we owe customers"
     * has no meaningful 7-day version.
     *
     * @return array<string, mixed>
     */
    private function money(): array
    {
        $platform = fn (AccountKind $kind) => (int) LedgerAccount::whereNull('owner_type')
            ->where('kind', $kind)->value('balance_kobo');

        $owned = fn (AccountKind $kind) => (int) LedgerAccount::where('kind', $kind)->sum('balance_kobo');

        return [
            // Recognised only when a reward clears, so this is earned revenue
            // rather than money that happens to be sitting here.
            'platform_revenue_kobo' => $platform(AccountKind::PlatformRevenue),

            // What we owe: customers' withdrawable balances, and merchants'
            // unspent wallets.
            'customer_balances_kobo' => $owned(AccountKind::UserAvailable),
            'merchant_wallets_kobo' => $owned(AccountKind::BusinessAvailable),

            // Reserved against pending rewards — neither the merchant's to
            // spend nor the customer's to withdraw, yet.
            'held_kobo' => $owned(AccountKind::BusinessHeld),

            /*
             * The boundary with the outside world. It carries the negative of
             * everything the system holds, which is what makes the global sum
             * zero — so if this plus everything else is not zero, the books
             * are wrong and `GET admin/reconcile` will say so.
             */
            'settlement_kobo' => $platform(AccountKind::Settlement),
        ];
    }

    /** @return array<string, mixed> */
    private function growth(Carbon $since, Carbon $previousSince): array
    {
        $now = now();

        $count = fn (string $model, string $column) => fn (Carbon $from, Carbon $to) => $model::whereBetween($column, [$from, $to])->count();

        $signups = $count(User::class, 'created_at');
        $merchants = $count(Business::class, 'created_at');
        $synced = $count(Connection::class, 'synced_at');

        $broken = fn (Carbon $from, Carbon $to) => Connection::where('status', Connection::BROKEN)
            ->whereBetween('broken_at', [$from, $to])->count();

        return [
            'signups' => $this->pair($signups($since, $now), $signups($previousSince, $since)),
            'businesses' => $this->pair($merchants($since, $now), $merchants($previousSince, $since)),
            'connections' => $this->pair($synced($since, $now), $synced($previousSince, $since)),
            'connections_broken' => $this->pair($broken($since, $now), $broken($previousSince, $since)),

            'total_users' => User::count(),
            'total_businesses' => Business::count(),
            'suspended_users' => User::whereNotNull('suspended_at')->count(),
            'suspended_businesses' => Business::whereNotNull('suspended_at')->count(),
        ];
    }

    /**
     * Sync rewards by state, and the story-view rewards alongside them.
     *
     * Two products, counted separately, because they are priced separately —
     * conflating them would hide which one is actually costing money.
     *
     * @return array<string, mixed>
     */
    private function rewards(): array
    {
        return [
            'sync' => $this->byStatus(fn () => Reward::query()),
            'story_views' => $this->byStatus(fn () => StoryViewReward::query()),
        ];
    }

    /**
     * A fresh builder per call, because a query cannot be counted and summed
     * twice without one of them inheriting the other's aggregate.
     *
     * @param  callable(): Builder<covariant Model>  $rows
     * @return array<string, array{count: int, total_kobo: int}>
     */
    private function byStatus(callable $rows): array
    {
        return collect(RewardStatus::cases())
            ->mapWithKeys(fn (RewardStatus $status) => [
                $status->value => [
                    'count' => $rows()->where('status', $status->value)->count(),
                    'total_kobo' => (int) $rows()->where('status', $status->value)->sum('amount_kobo'),
                ],
            ])
            ->all();
    }

    /** @return array<string, mixed> */
    private function stories(Carbon $since): array
    {
        return [
            'published' => Story::where('published_at', '>=', $since)->count(),
            'views' => StoryView::where('viewed_at', '>=', $since)->count(),

            // A view that met the watch-time rule and therefore cost money.
            'qualified_views' => StoryView::whereNotNull('qualified_at')
                ->where('qualified_at', '>=', $since)->count(),

            'campaign_spend_kobo' => (int) StoryViewReward::where('created_at', '>=', $since)
                ->sum('amount_kobo'),
        ];
    }

    /**
     * What is waiting for a human.
     *
     * These drive the badges in the sidebar, so they are the numbers most
     * likely to be read at a glance and least likely to be read carefully.
     *
     * @return array<string, int>
     */
    private function queues(): array
    {
        return [
            'pending_payouts' => Payout::where('status', Payout::PENDING_APPROVAL)->count(),
            'pending_stories' => Story::where('moderation_status', Story::MODERATION_PENDING)
                ->where('status', Story::READY)->count(),
            'open_flags' => ConnectionFlag::where('status', ConnectionFlag::OPEN)->count(),
            'pending_data_requests' => DataRequest::where('status', DataRequest::PENDING)->count(),
            'pending_top_ups' => TopUp::where('status', TopUp::PENDING)->count(),
        ];
    }

    /** @return array{current: int, previous: int, delta: float|null} */
    private function pair(int $current, int $previous): array
    {
        return [
            'current' => $current,
            'previous' => $previous,

            // Null rather than 100%: growth from nothing is not a percentage,
            // and rendering it as one makes an empty week look like a triumph.
            'delta' => $previous === 0 ? null : round(($current - $previous) / $previous, 4),
        ];
    }
}
