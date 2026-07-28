<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Ledger\Wallet;
use App\Domain\Payments\RequestPayout;
use App\Domain\Rewards\RewardStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\Payments\AddBankAccountRequest;
use App\Http\Requests\Payments\RequestPayoutRequest;
use App\Jobs\SendPayoutTransfer;
use App\Models\BankAccount;
use App\Models\LedgerEntry;
use App\Models\Payout;
use App\Models\Reward;
use App\Services\Payments\PaystackClient;
use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class WalletController extends Controller
{
    public function __construct(private readonly Wallet $wallet) {}

    /**
     * The balance card.
     *
     * R8 — the pending figure is SUMMED from pending rewards, never stored.
     * There is no second number to drift, so the card, the withdraw screen
     * and the ledger cannot disagree.
     */
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();

        $pending = Money::fromKobo((int) Reward::where('user_id', $user->id)
            ->where('status', RewardStatus::Pending)
            ->sum('amount_kobo'));

        $available = $this->wallet->forUser($user)->balance();

        return response()->json([
            'available_kobo' => $available->kobo,
            'pending_kobo' => $pending->kobo,
            'lifetime_earned_kobo' => (int) Reward::where('user_id', $user->id)
                ->where('status', RewardStatus::Cleared)
                ->sum('amount_kobo'),
            'withdrawal' => [
                'min_kobo' => (int) config('nelo.withdrawal.min_kobo'),
                'max_kobo' => (int) config('nelo.withdrawal.max_kobo'),
                'can_withdraw' => $available->greaterThanOrEqual(
                    Money::fromKobo((int) config('nelo.withdrawal.min_kobo'))
                ),
            ],
        ]);
    }

    /** Rewards still inside their clearance window. */
    public function pending(Request $request): JsonResponse
    {
        $rewards = Reward::where('user_id', $request->user()->id)
            ->where('status', RewardStatus::Pending)
            ->with('business:id,name')
            ->orderBy('clears_at')
            ->get()
            ->map(fn (Reward $reward) => [
                'id' => $reward->id,
                'business' => $reward->business->name,
                'amount_kobo' => $reward->amount_kobo,
                'synced_at' => $reward->synced_at->toIso8601String(),
                'clears_at' => $reward->clears_at->toIso8601String(),
                'days_remaining' => $reward->daysRemaining(),
            ]);

        return response()->json(['data' => $rewards]);
    }

    /** The statement, straight off the ledger rather than a parallel table. */
    public function transactions(Request $request): JsonResponse
    {
        $account = $this->wallet->forUser($request->user());

        $entries = LedgerEntry::where('account_id', $account->id)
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
            ]);

        return response()->json($entries);
    }

    public function bankAccounts(Request $request): JsonResponse
    {
        return response()->json([
            'data' => $request->user()->bankAccounts()->get()->map(fn (BankAccount $account) => [
                'id' => $account->id,
                'bank_name' => $account->bank_name,
                'masked_number' => $account->maskedNumber(),
                'account_name' => $account->account_name,
                'is_payable' => $account->isPayable(),
            ]),
        ]);
    }

    /**
     * Add a payout destination.
     *
     * The account name is resolved with the bank and stored from THEIR
     * answer. The customer never supplies it — a typed name that does not
     * match the number is how a payout reaches a stranger.
     */
    public function addBankAccount(AddBankAccountRequest $request, PaystackClient $paystack): JsonResponse
    {
        $resolved = $paystack->resolveAccount(
            $request->string('account_number')->toString(),
            $request->string('bank_code')->toString(),
        );

        $account = $request->user()->bankAccounts()->updateOrCreate(
            [
                'account_number' => $request->string('account_number')->toString(),
                'bank_code' => $request->string('bank_code')->toString(),
            ],
            [
                'account_name' => $resolved['account_name'],
                'bank_name' => $request->string('bank_name')->toString(),
                'resolved_at' => now(),
                'is_default' => true,
            ],
        );

        if ($account->paystack_recipient_code === null) {
            $recipient = $paystack->createTransferRecipient($account);

            $account->forceFill([
                'paystack_recipient_code' => $recipient['recipient_code'] ?? null,
            ])->save();
        }

        return response()->json([
            'id' => $account->id,
            'account_name' => $account->account_name,
            'masked_number' => $account->maskedNumber(),
            'bank_name' => $account->bank_name,
            'is_payable' => $account->fresh()->isPayable(),
        ], 201);
    }

    /** Withdraw. Every bound is re-checked here, whatever the app allowed. */
    public function withdraw(RequestPayoutRequest $request, RequestPayout $requestPayout): JsonResponse
    {
        $account = BankAccount::findOrFail($request->integer('bank_account_id'));

        $payout = $requestPayout(
            user: $request->user(),
            account: $account,
            amount: Money::fromKobo((int) $request->integer('amount_kobo')),
        );

        // Only released to the provider once it needs no human. Above the
        // threshold it waits in the review queue.
        if ($payout->status === Payout::QUEUED) {
            SendPayoutTransfer::dispatch($payout->id);
        }

        return response()->json([
            'id' => $payout->id,
            'status' => $payout->status,
            'amount_kobo' => $payout->amount_kobo,
            'reference' => $payout->reference,
            'under_review' => $payout->status === Payout::PENDING_APPROVAL,
        ], 202);
    }

    public function payouts(Request $request): JsonResponse
    {
        return response()->json(
            Payout::where('user_id', $request->user()->id)
                ->with('bankAccount')
                ->latest('requested_at')
                ->paginate(20)
                ->through(fn (Payout $payout) => [
                    'id' => $payout->id,
                    'amount_kobo' => $payout->amount_kobo,
                    'status' => $payout->status,
                    'bank' => $payout->bankAccount->bank_name,
                    'masked_number' => $payout->bankAccount->maskedNumber(),
                    'requested_at' => $payout->requested_at->toIso8601String(),
                    'completed_at' => $payout->completed_at?->toIso8601String(),
                    'failure_reason' => $payout->failure_reason,
                ])
        );
    }
}
