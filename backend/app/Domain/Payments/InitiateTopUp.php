<?php

declare(strict_types=1);

namespace App\Domain\Payments;

use App\Models\Business;
use App\Models\TopUp;
use App\Services\Payments\PaystackClient;
use App\Support\Money;
use Illuminate\Support\Facades\DB;

/**
 * Start a merchant top-up.
 *
 * Writes the row first, then asks Paystack. A checkout that exists at the
 * provider with no record here is unreconcilable; a record here with no
 * checkout is merely abandoned, which is an ordinary thing for a merchant to
 * do and costs nothing.
 *
 * Nothing is credited. The wallet moves on the webhook, and only there.
 */
final class InitiateTopUp
{
    public function __construct(private readonly PaystackClient $paystack) {}

    public function __invoke(Business $business, Money $amount, string $email): TopUp
    {
        $topUp = DB::transaction(fn () => TopUp::create([
            'business_id' => $business->id,
            'amount_kobo' => $amount->kobo,
            'status' => TopUp::PENDING,
            'reference' => PaystackClient::reference('NELO_TU'),
        ]));

        $data = $this->paystack->initializeTransaction(
            reference: $topUp->reference,
            amount: $amount,
            email: $email,
            metadata: ['business_id' => $business->id, 'top_up_id' => $topUp->id],
        );

        $topUp->forceFill([
            'authorization_url' => $data['authorization_url'] ?? null,
            'paystack_reference' => $data['reference'] ?? $topUp->reference,
        ])->save();

        return $topUp;
    }
}
