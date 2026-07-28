<?php

declare(strict_types=1);

namespace App\Domain\Payments;

use App\Models\Payout;
use App\Models\TopUp;
use App\Support\Money;
use Illuminate\Support\Facades\Log;

/**
 * Turns a Paystack event into a movement of money.
 *
 * Every branch looks the row up by OUR reference, not by theirs. A payload
 * that names a transfer we never initiated gets logged and dropped rather
 * than creating one — a webhook is an instruction to update something that
 * already exists, never to bring it into being.
 */
final class HandlePaystackEvent
{
    public function __construct(
        private readonly SettleTopUp $settleTopUp,
        private readonly RefundFailedPayout $refundPayout,
    ) {}

    public function __invoke(string $event, array $data): void
    {
        match ($event) {
            'charge.success' => $this->chargeSucceeded($data),
            'transfer.success' => $this->transferSucceeded($data),
            'transfer.failed' => $this->transferFailed($data, Payout::FAILED),
            'transfer.reversed' => $this->transferFailed($data, Payout::REVERSED),
            default => Log::info('Paystack event ignored', ['event' => $event]),
        };
    }

    private function chargeSucceeded(array $data): void
    {
        $topUp = TopUp::where('reference', $data['reference'] ?? '')->first();

        if ($topUp === null) {
            Log::warning('charge.success for an unknown reference', [
                'reference' => $data['reference'] ?? null,
            ]);

            return;
        }

        // The amount PAYSTACK reports, not the one we asked for. They can
        // differ, and crediting the request would hand out money nobody paid.
        ($this->settleTopUp)(
            $topUp,
            Money::fromKobo((int) ($data['amount'] ?? 0)),
            $data,
        );
    }

    private function transferSucceeded(array $data): void
    {
        $payout = $this->findPayout($data);

        if ($payout === null || ! $payout->isOpen()) {
            return;
        }

        // Nothing moves on the ledger here: the debit happened when the
        // payout was requested. Success is only the confirmation that the
        // money we already sent away actually arrived.
        $payout->forceFill([
            'status' => Payout::SUCCESS,
            'completed_at' => now(),
            'paystack_transfer_code' => $data['transfer_code'] ?? $payout->paystack_transfer_code,
            'gateway_response' => $data,
        ])->save();
    }

    private function transferFailed(array $data, string $status): void
    {
        $payout = $this->findPayout($data);

        if ($payout === null) {
            Log::warning('transfer event for an unknown payout', [
                'reference' => $data['reference'] ?? null,
            ]);

            return;
        }

        ($this->refundPayout)(
            $payout,
            $status,
            $data['reason'] ?? $data['gateway_response'] ?? 'The transfer did not go through.',
        );
    }

    private function findPayout(array $data): ?Payout
    {
        return Payout::where('reference', $data['reference'] ?? '')->first()
            ?? Payout::where('paystack_transfer_code', $data['transfer_code'] ?? '')->first();
    }
}
