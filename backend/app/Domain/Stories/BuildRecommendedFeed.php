<?php

declare(strict_types=1);

namespace App\Domain\Stories;

use App\Models\Story;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

/**
 * Builds the prioritized status rail / feed for a customer using the multi-factor
 * recommendation algorithm defined in reference/algotithm.md.
 *
 * Scoring Formula:
 * S_i = w1 * M_i + w2 * (1 / (1 + Δt_i)) + w3 * T_i + w4 * E_i
 *
 * Factors:
 * 1. Category / Interest Match (w1 = 0.30)
 * 2. Recency / Time Decay      (w2 = 0.20)
 * 3. Advertiser Tier           (w3 = 0.15)
 * 4. Historical Engagement     (w4 = 0.10)
 */
final class BuildRecommendedFeed
{
    public const WEIGHT_MATCH = 0.30;

    public const WEIGHT_RECENCY = 0.20;

    public const WEIGHT_TIER = 0.15;

    public const WEIGHT_ENGAGEMENT = 0.10;

    /**
     * @return LengthAwarePaginator<int, Story>
     */
    public function __invoke(User $user, int $perPage = 30): LengthAwarePaginator
    {
        $driver = DB::connection()->getDriverName();

        // Cross-database time difference in elapsed hours
        $hoursDiffSql = match ($driver) {
            'sqlite' => "MAX(0.0, (strftime('%s', 'now') - strftime('%s', COALESCE(stories.published_at, stories.created_at))) / 3600.0)",
            default => 'MAX(0.0, TIMESTAMPDIFF(SECOND, COALESCE(stories.published_at, stories.created_at), NOW()) / 3600.0)',
        };

        $userInterests = $user->interests()->pluck('interests.id');

        return Story::query()
            ->live()
            // Consent boundary: customer only sees businesses in their target interests
            ->whereHas('business', fn (Builder $q) => $q
                ->whereNull('suspended_at')
                ->whereHas('targetInterests', fn (Builder $i) => $i->whereIn('interests.id', $userInterests)))
            ->with(['business:id,name,category,verified_at,verification_tier', 'campaign'])
            ->select('stories.*')
            ->selectRaw("
                (
                    -- 1. Category / Interest Match Score (w1 = 0.30)
                    (? * (CASE WHEN EXISTS (
                        SELECT 1 FROM business_interest bi
                        JOIN interest_user iu ON bi.interest_id = iu.interest_id
                        WHERE bi.business_id = stories.business_id AND iu.user_id = ?
                    ) THEN 1.0 ELSE 0.0 END)) +

                    -- 2. Recency Score with Inverse Decay (w2 = 0.20)
                    (? * (1.0 / (1.0 + {$hoursDiffSql}))) +

                    -- 3. Advertiser Tier Score (w3 = 0.15)
                    (? * (CASE
                        WHEN stories.plan_tier IN ('enterprise', 'business_max') THEN 1.0
                        WHEN stories.plan_tier = 'pro' THEN 0.8
                        WHEN stories.plan_tier = 'starter' THEN 0.5
                        ELSE 0.2
                    END)) +

                    -- 4. Historical Engagement / Completion Rate Score (w4 = 0.10)
                    (? * (CASE
                        WHEN stories.view_count > 0 THEN
                            (SELECT COUNT(*) FROM story_views sv WHERE sv.story_id = stories.id AND sv.qualified_at IS NOT NULL) * 1.0 / stories.view_count
                        ELSE 0.5
                    END))
                ) as relevance_score", [
                self::WEIGHT_MATCH, $user->id,
                self::WEIGHT_RECENCY,
                self::WEIGHT_TIER,
                self::WEIGHT_ENGAGEMENT,
            ])
            // 1. Paid contractual guarantee: Pinned stories appear first
            ->orderByRaw('pinned_until IS NOT NULL AND pinned_until >= ? DESC', [now()])
            // 2. Unseen priority: stories not yet viewed today come before viewed ones
            ->orderByRaw('CASE WHEN EXISTS (
                SELECT 1 FROM story_views sv
                WHERE sv.story_id = stories.id AND sv.user_id = ? AND sv.viewed_at >= ?
            ) THEN 1 ELSE 0 END ASC', [$user->id, now()->subDay()])
            // 3. Ranked by the mathematical recommendation score
            ->orderByDesc('relevance_score')
            ->orderByDesc('published_at')
            ->paginate($perPage);
    }
}
