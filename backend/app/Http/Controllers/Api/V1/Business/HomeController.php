<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Business;

use App\Domain\Ledger\Wallet;
use App\Http\Controllers\Controller;
use App\Models\Connection;
use App\Models\Story;
use App\Models\SyncRequest;
use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Everything the merchant dashboard shows, in one call.
 *
 * The figures here are the ones a merchant decides with: how many customers
 * they have reached, how often an ask is accepted, and how many more syncs
 * the balance buys. That last one is the point — a merchant plans in syncs,
 * not in naira, and being told "₦720" when they are asking "how many more
 * people?" makes them do arithmetic the server can do properly.
 *
 * Acceptance rate is deliberately lifetime rather than a rolling window. A
 * short window swings wildly on small numbers, and a merchant reading 0% after
 * two unanswered asks would draw a conclusion the data does not support.
 */
final class HomeController extends Controller
{
    public function __construct(private readonly Wallet $wallet) {}

    public function __invoke(Request $request): JsonResponse
    {
        $business = $request->user()->business;

        $available = $this->wallet->forBusiness($business)->balance();
        $held = $this->wallet->heldFor($business)->balance();
        $price = Money::fromKobo((int) config('nelo.sync_price_kobo'));

        $answered = SyncRequest::where('business_id', $business->id)
            ->where('initiator', SyncRequest::FROM_BUSINESS)
            ->whereIn('status', [SyncRequest::ACCEPTED, SyncRequest::DECLINED])
            ->count();

        $accepted = SyncRequest::where('business_id', $business->id)
            ->where('initiator', SyncRequest::FROM_BUSINESS)
            ->where('status', SyncRequest::ACCEPTED)
            ->count();

        return response()->json([
            'wallet' => [
                'available_kobo' => $available->kobo,
                'held_kobo' => $held->kobo,
                'sync_price_kobo' => $price->kobo,
                'syncs_affordable' => intdiv($available->kobo, max($price->kobo, 1)),
            ],

            'summary' => [
                'synced_customers' => Connection::where('business_id', $business->id)
                    ->where('status', Connection::ACTIVE)
                    ->count(),

                // Requests waiting on THIS merchant — customers who reached
                // out first. The badge counts work to do, not work sent.
                'requests_awaiting_you' => SyncRequest::where('business_id', $business->id)
                    ->where('initiator', SyncRequest::FROM_CUSTOMER)
                    ->pending()
                    ->count(),

                'requests_you_sent' => SyncRequest::where('business_id', $business->id)
                    ->where('initiator', SyncRequest::FROM_BUSINESS)
                    ->pending()
                    ->count(),

                // Null rather than zero when nothing has been answered yet:
                // "0%" and "no data" are different claims, and only one of
                // them is true for a merchant who has just signed up.
                'acceptance_rate' => $answered === 0
                    ? null
                    : (int) round($accepted / $answered * 100),

                'live_stories' => Story::where('business_id', $business->id)
                    ->live()
                    ->count(),
            ],

            'recent' => $this->recent($business->id),
        ]);
    }

    /**
     * The latest connections, for the "who just synced" strip.
     *
     * No phone numbers. The merchant already received the number at
     * acceptance through the connection payload and wrote it to their device;
     * repeating it on a dashboard would be a second disclosure with no second
     * consent behind it.
     */
    private function recent(int $businessId): array
    {
        return Connection::where('business_id', $businessId)
            ->where('status', Connection::ACTIVE)
            ->with('user:id,name,lga,state')
            ->latest('synced_at')
            ->limit(8)
            ->get()
            ->map(fn (Connection $connection) => [
                'id' => $connection->id,
                'name' => $connection->user->name,
                'city' => $connection->user->lga,
                'synced_at' => $connection->synced_at->toIso8601String(),
            ])
            ->all();
    }
}
