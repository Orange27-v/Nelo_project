<?php

declare(strict_types=1);

namespace App\Jobs;

use App\Domain\Payments\RefundFailedPayout;
use App\Models\Payout;
use App\Services\Payments\PaystackClient;
use App\Services\Payments\PaystackException;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

/**
 * Hands a queued payout to Paystack.
 *
 * Safe to retry because the reference is ours and unique: Paystack rejects a
 * duplicate rather than sending a second transfer. When the retries run out
 * the money is returned, so a customer is never left with a balance that
 * vanished into a job that quietly died.
 */
class SendPayoutTransfer implements ShouldBeUnique, ShouldQueue
{
    use Queueable;

    public int $tries = 3;

    public array $backoff = [30, 300];

    public function __construct(public readonly int $payoutId) {}

    public function uniqueId(): string
    {
        return (string) $this->payoutId;
    }

    public function handle(PaystackClient $paystack): void
    {
        $payout = Payout::with('bankAccount')->find($this->payoutId);

        if ($payout === null || $payout->status !== Payout::QUEUED) {
            return;
        }

        $payout->forceFill(['status' => Payout::PROCESSING])->save();

        $data = $paystack->initiateTransfer(
            reference: $payout->reference,
            amount: $payout->amount(),
            recipientCode: $payout->bankAccount->paystack_recipient_code,
            reason: 'Nelo earnings withdrawal',
        );

        // Still PROCESSING: 'otp' or 'pending' from Paystack means the money
        // has not moved yet. Only the webhook says it arrived.
        $payout->forceFill([
            'paystack_transfer_code' => $data['transfer_code'] ?? null,
            'gateway_response' => $data,
        ])->save();
    }

    /**
     * Out of retries. The money left the customer's balance when they asked,
     * so it has to come back — a failed job must never be the reason someone
     * is short.
     */
    public function failed(?\Throwable $e): void
    {
        $payout = Payout::find($this->payoutId);

        if ($payout === null) {
            return;
        }

        app(RefundFailedPayout::class)(
            $payout,
            Payout::FAILED,
            $e instanceof PaystackException
                ? $e->getMessage()
                : 'We could not complete the transfer.',
        );
    }
}
