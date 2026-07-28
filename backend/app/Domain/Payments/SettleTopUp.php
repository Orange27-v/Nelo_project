<?php

declare(strict_types=1);

namespace App\Domain\Payments;

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Models\TopUp;
use App\Support\Money;
use Illuminate\Support\Facades\DB;

/**
 * Money confirmed in: credit the merchant's wallet.
 *
 * Driven by the webhook, never by the browser returning to a success URL — a
 * browser visiting a URL proves only that a browser visited a URL.
 *
 * The amount credited is the one PAYSTACK reports, not the one we asked for.
 * They can differ: a customer can edit the amount on some checkout flows, and
 * crediting the requested figure would hand out money nobody paid.
 *
 * Not `final`, unlike its neighbours: the webhook's retry behaviour can only
 * be proven by making settlement fail transiently, and that needs a seam.
 */
class SettleTopUp
{
    public function __construct(
        private readonly PostTransaction $post,
        private readonly Wallet $wallet,
    ) {}

    public function __invoke(TopUp $topUp, Money $paid, array $gatewayResponse = []): bool
    {
        $settled = DB::transaction(function () use ($topUp, $paid, $gatewayResponse) {
            $fresh = TopUp::whereKey($topUp->id)->lockForUpdate()->first();

            if ($fresh === null || $fresh->isSettled()) {
                return null;
            }

            $fresh->forceFill([
                'status' => TopUp::SUCCESS,
                'amount_kobo' => $paid->kobo,
                'paid_at' => now(),
                'gateway_response' => $gatewayResponse ?: null,
            ])->save();

            return $fresh;
        });

        if ($settled === null) {
            return false;
        }

        $transaction = ($this->post)(
            type: 'topup.settle',
            legs: [
                Leg::debit($this->wallet->settlement(), $paid),
                Leg::credit($this->wallet->forBusiness($settled->business), $paid),
            ],
            // Keyed on the reference rather than the row, so a replay that
            // somehow reached this far still credits exactly once.
            idempotencyKey: "topup:{$settled->reference}",
            reference: $settled,
        );

        $settled->forceFill(['ledger_transaction_id' => $transaction->id])->save();

        return true;
    }
}
