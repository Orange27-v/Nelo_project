<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Business;

use App\Domain\Ledger\Wallet;
use App\Domain\Payments\InitiateTopUp;
use App\Http\Controllers\Controller;
use App\Http\Requests\Payments\TopUpRequest;
use App\Models\LedgerEntry;
use App\Models\TopUp;
use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class WalletController extends Controller
{
    public function __construct(private readonly Wallet $wallet) {}

    /**
     * Available and held, shown separately.
     *
     * A merchant seeing one combined figure would budget against money that
     * is already committed to connections in their clearance window.
     */
    public function show(Request $request): JsonResponse
    {
        $business = $request->user()->business;

        $available = $this->wallet->forBusiness($business)->balance();
        $held = $this->wallet->heldFor($business)->balance();
        $price = Money::fromKobo((int) config('nelo.sync_price_kobo'));

        return response()->json([
            'available_kobo' => $available->kobo,
            'held_kobo' => $held->kobo,
            'sync_price_kobo' => $price->kobo,
            // The number a merchant actually plans with.
            'syncs_affordable' => intdiv($available->kobo, max($price->kobo, 1)),
        ]);
    }

    public function transactions(Request $request): JsonResponse
    {
        $account = $this->wallet->forBusiness($request->user()->business);

        return response()->json(
            LedgerEntry::where('account_id', $account->id)
                ->with('transaction')
                ->latest('id')
                ->paginate(30)
                ->through(fn (LedgerEntry $entry) => [
                    'id' => $entry->id,
                    'type' => $entry->transaction->type,
                    'is_credit' => $entry->direction === 'credit',
                    'amount_kobo' => $entry->amount_kobo,
                    'balance_after_kobo' => $entry->balance_after_kobo,
                    'occurred_at' => $entry->created_at->toIso8601String(),
                ])
        );
    }

    /**
     * Start a top-up.
     *
     * Returns a checkout URL and nothing else. The wallet moves when the
     * webhook confirms the money, not when the browser comes back.
     */
    public function topUp(TopUpRequest $request, InitiateTopUp $initiate): JsonResponse
    {
        $business = $request->user()->business;

        $topUp = $initiate(
            business: $business,
            amount: Money::fromKobo((int) $request->integer('amount_kobo')),
            email: $business->email ?? "business+{$business->id}@nelo.app",
        );

        return response()->json([
            'id' => $topUp->id,
            'reference' => $topUp->reference,
            'amount_kobo' => $topUp->amount_kobo,
            'authorization_url' => $topUp->authorization_url,
        ], 201);
    }

    public function topUps(Request $request): JsonResponse
    {
        return response()->json(
            TopUp::where('business_id', $request->user()->business->id)
                ->latest('id')
                ->paginate(20)
                ->through(fn (TopUp $topUp) => [
                    'id' => $topUp->id,
                    'reference' => $topUp->reference,
                    'amount_kobo' => $topUp->amount_kobo,
                    'status' => $topUp->status,
                    'paid_at' => $topUp->paid_at?->toIso8601String(),
                ])
        );
    }
}
