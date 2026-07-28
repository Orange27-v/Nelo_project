<?php

declare(strict_types=1);

namespace App\Models;

use App\Support\Money;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * A merchant funding their wallet.
 *
 * @property int $id
 * @property int $business_id
 * @property int $amount_kobo
 * @property string $status
 * @property string $reference
 * @property string|null $authorization_url
 * @property string|null $paystack_reference
 * @property Carbon|null $paid_at
 * @property string|null $ledger_transaction_id
 * @property array<array-key, mixed>|null $gateway_response
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Business $business
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereAmountKobo($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereAuthorizationUrl($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereBusinessId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereGatewayResponse($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereLedgerTransactionId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp wherePaidAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp wherePaystackReference($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereReference($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereStatus($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|TopUp whereUpdatedAt($value)
 *
 * @mixin \Eloquent
 */
class TopUp extends Model
{
    public const PENDING = 'pending';

    public const SUCCESS = 'success';

    public const FAILED = 'failed';

    public const ABANDONED = 'abandoned';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'paid_at' => 'datetime',
            'gateway_response' => 'array',
        ];
    }

    /** @return BelongsTo<Business, $this> */
    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    public function amount(): Money
    {
        return Money::fromKobo($this->amount_kobo);
    }

    public function isSettled(): bool
    {
        return $this->status === self::SUCCESS;
    }
}
