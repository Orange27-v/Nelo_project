<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Business;

use App\Http\Controllers\Controller;
use App\Models\Connection;
use App\Models\Story;
use App\Models\SyncRequest;
use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * What actually happened, over a chosen window.
 *
 * Every figure here is counted from a table. The screen this feeds used to
 * generate its own numbers — 12,400 reach, 72% accepted, three named reels —
 * and a merchant deciding how much to spend on the strength of invented
 * figures is the worst possible use of a made-up number.
 *
 * Where the data does not exist, the answer is an empty list rather than a
 * plausible one. A merchant who has posted nothing should see that they have
 * posted nothing.
 */
final class InsightsController extends Controller
{
    /** Windows the app may ask for. Anything else falls back to 30 days. */
    private const PERIODS = [7, 30, 90];

    public function __invoke(Request $request): JsonResponse
    {
        $business = $request->user()->business;

        $days = in_array((int) $request->integer('period', 30), self::PERIODS, true)
            ? (int) $request->integer('period', 30)
            : 30;

        $since = now()->subDays($days);

        // The window before this one, same length, so a delta compares like
        // with like rather than against a month whatever the window.
        $previousSince = (clone $since)->subDays($days);

        return response()->json([
            'period_days' => $days,

            'overview' => $this->overview($business->id, $since, $previousSince),
            'stories' => $this->stories($business->id, $since),
            'syncs_by_location' => $this->syncsBy($business->id, $since, 'users.lga'),
            'syncs_by_interest' => $this->syncsByInterest($business->id, $since),
            'syncs_by_hour' => $this->syncsByHour($business->id, $since),
            'syncs_by_gender' => $this->syncsBy($business->id, $since, 'users.gender'),
        ]);
    }

    /**
     * The four headline tiles.
     *
     * Reach is unique viewers of this merchant's stories, not impressions —
     * `story_views` is unique on (story, user) precisely so a merchant paying
     * for reach learns how many people saw it rather than how many times a
     * scroll bounced.
     */
    private function overview(int $businessId, Carbon $since, Carbon $previousSince): array
    {
        $syncs = fn (Carbon $from, Carbon $to) => Connection::where('business_id', $businessId)
            ->whereBetween('synced_at', [$from, $to])
            ->count();

        $reach = fn (Carbon $from, Carbon $to) => DB::table('story_views')
            ->join('stories', 'stories.id', '=', 'story_views.story_id')
            ->where('stories.business_id', $businessId)
            ->whereBetween('story_views.viewed_at', [$from, $to])
            ->distinct()
            ->count('story_views.user_id');

        $now = now();

        $currentSyncs = $syncs($since, $now);
        $previousSyncs = $syncs($previousSince, $since);

        $currentReach = $reach($since, $now);
        $previousReach = $reach($previousSince, $since);

        $answered = SyncRequest::where('business_id', $businessId)
            ->where('initiator', SyncRequest::FROM_BUSINESS)
            ->whereIn('status', [SyncRequest::ACCEPTED, SyncRequest::DECLINED])
            ->where('responded_at', '>=', $since)
            ->count();

        $accepted = SyncRequest::where('business_id', $businessId)
            ->where('initiator', SyncRequest::FROM_BUSINESS)
            ->where('status', SyncRequest::ACCEPTED)
            ->where('responded_at', '>=', $since)
            ->count();

        $price = Money::fromKobo((int) config('nelo.sync_price_kobo'));

        return [
            'reach' => $currentReach,
            'reach_delta' => $this->delta($currentReach, $previousReach),

            'syncs' => $currentSyncs,
            'syncs_delta' => $this->delta($currentSyncs, $previousSyncs),

            // Null, not zero, when nothing was answered in the window.
            'acceptance_rate' => $answered === 0
                ? null
                : (int) round($accepted / $answered * 100),

            // What the syncs in this window cost, at the price they were
            // charged at. Derived from the count rather than summed off the
            // ledger because the ledger is per-transaction and this is the
            // merchant's own "what did reaching these people cost me".
            'spent_kobo' => $currentSyncs * $price->kobo,
        ];
    }

    /**
     * Per-story performance.
     *
     * `syncs` is the number that ties content to money: requests whose source
     * was this story. It is only ever as good as the attribution the app
     * sends, which is why a story that was never opened from shows zero
     * rather than a share of the total.
     */
    private function stories(int $businessId, Carbon $since): array
    {
        return Story::where('business_id', $businessId)
            ->where('created_at', '>=', $since)
            ->latest('id')
            ->limit(20)
            ->get()
            ->map(fn (Story $story) => [
                'id' => $story->id,
                'caption' => $story->caption,
                'kind' => $story->kind,
                'posted_at' => $story->published_at?->toIso8601String(),
                'views' => $story->view_count,
                'reactions' => $story->reaction_count,
                'shares' => $story->share_count,
                'syncs' => SyncRequest::where('source_type', $story->getMorphClass())
                    ->where('source_id', $story->id)
                    ->count(),
            ])
            ->all();
    }

    /**
     * Connections grouped by a column on the customer.
     *
     * Aggregate only, and only over people who chose to connect with this
     * merchant. A merchant learns the shape of who syncs with them; they do
     * not learn who any individual is beyond the connection they already have.
     */
    private function syncsBy(int $businessId, Carbon $since, string $column): array
    {
        return DB::table('connections')
            ->join('users', 'users.id', '=', 'connections.user_id')
            ->where('connections.business_id', $businessId)
            ->where('connections.synced_at', '>=', $since)
            ->whereNotNull($column)
            ->select($column.' as label', DB::raw('count(*) as value'))
            ->groupBy($column)
            ->orderByDesc('value')
            ->limit(6)
            ->get()
            ->map(fn ($row) => [
                'label' => (string) $row->label,
                'value' => (int) $row->value,
            ])
            ->all();
    }

    private function syncsByInterest(int $businessId, Carbon $since): array
    {
        return DB::table('connections')
            ->join('interest_user', 'interest_user.user_id', '=', 'connections.user_id')
            ->join('interests', 'interests.id', '=', 'interest_user.interest_id')
            ->where('connections.business_id', $businessId)
            ->where('connections.synced_at', '>=', $since)
            ->select('interests.name as label', DB::raw('count(*) as value'))
            ->groupBy('interests.name')
            ->orderByDesc('value')
            ->limit(6)
            ->get()
            ->map(fn ($row) => [
                'label' => (string) $row->label,
                'value' => (int) $row->value,
            ])
            ->all();
    }

    /**
     * When people sync, in three-hour buckets.
     *
     * Done in PHP rather than in SQL because the hour function differs
     * between MySQL and SQLite, and a report that only works on one of them
     * is a report that breaks in tests or in production.
     */
    private function syncsByHour(int $businessId, Carbon $since): array
    {
        $buckets = array_fill_keys(['12a', '3a', '6a', '9a', '12p', '3p', '6p', '9p'], 0);
        $labels = array_keys($buckets);

        Connection::where('business_id', $businessId)
            ->where('synced_at', '>=', $since)
            ->pluck('synced_at')
            ->each(function (Carbon $at) use (&$buckets, $labels): void {
                $buckets[$labels[intdiv($at->hour, 3)]]++;
            });

        return collect($buckets)
            ->map(fn (int $value, string $label) => [
                'label' => $label,
                'value' => $value,
            ])
            ->values()
            ->all();
    }

    /** Null when there is nothing to compare against, so no arrow is drawn. */
    private function delta(int $current, int $previous): ?float
    {
        if ($previous === 0) {
            return null;
        }

        return round(($current - $previous) / $previous, 4);
    }
}
