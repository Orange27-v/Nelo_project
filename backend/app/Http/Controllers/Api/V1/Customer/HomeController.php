<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\RewardStatus;
use App\Http\Controllers\Controller;
use App\Models\Connection;
use App\Models\Reward;
use App\Models\SyncRequest;
use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Everything the customer home screen shows, in one call.
 *
 * The screen has a balance card, a pending-rewards figure, an activity feed
 * and a count of waiting requests. Fetching those separately would be four
 * round trips on every open, on a mobile network, before anything renders —
 * so they are assembled here.
 *
 * Discover and the story rail stay separate: they paginate, and they are the
 * two things a customer scrolls.
 */
final class HomeController extends Controller
{
    public function __construct(private readonly Wallet $wallet) {}

    public function __invoke(Request $request): JsonResponse
    {
        $user = $request->user();

        $available = $this->wallet->forUser($user)->balance();

        $pending = Money::fromKobo((int) Reward::where('user_id', $user->id)
            ->where('status', RewardStatus::Pending)
            ->sum('amount_kobo'));

        return response()->json([
            'wallet' => [
                'available_kobo' => $available->kobo,
                'pending_kobo' => $pending->kobo,
                'can_withdraw' => $available->greaterThanOrEqual(
                    Money::fromKobo((int) config('nelo.withdrawal.min_kobo'))
                ),
            ],

            'summary' => [
                'active_connections' => Connection::where('user_id', $user->id)
                    ->where('status', Connection::ACTIVE)
                    ->count(),
                'pending_rewards' => Reward::where('user_id', $user->id)
                    ->where('status', RewardStatus::Pending)
                    ->count(),
                // The badge on the Syncs tab. Requests waiting on THEM, not
                // ones they have sent.
                'requests_awaiting_you' => SyncRequest::where('user_id', $user->id)
                    ->where('initiator', SyncRequest::FROM_BUSINESS)
                    ->pending()
                    ->count(),
                'reward_kobo' => (int) config('nelo.reward_kobo'),
                'clearance_days' => (int) config('nelo.clearance_days'),
            ],

            'activity' => $this->activity($user->id),
        ]);
    }

    /**
     * The recent-activity feed.
     *
     * Built from rewards rather than from ledger entries: a customer wants to
     * read "Emeka Fashions — cleared" and "Anna's Bakery — 3 days left", which
     * is a story about connections. The ledger is the money's own record and
     * has its own screen.
     */
    private function activity(int $userId): array
    {
        return Reward::where('user_id', $userId)
            ->with('business:id,name')
            ->latest('synced_at')
            ->limit(10)
            ->get()
            ->map(fn (Reward $reward) => [
                'id' => $reward->id,
                'business' => $reward->business->name,
                'status' => $reward->status->value,
                'amount_kobo' => $reward->amount_kobo,
                'synced_at' => $reward->synced_at->toIso8601String(),
                'clears_at' => $reward->clears_at->toIso8601String(),
                'days_remaining' => $reward->daysRemaining(),
                'forfeit_reason' => $reward->forfeit_reason?->value,
            ])
            ->all();
    }
}
