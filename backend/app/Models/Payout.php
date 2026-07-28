<?php

declare(strict_types=1);

namespace App\Models;

use App\Support\Money;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * A customer withdrawing earnings to their own bank account.
 *
 * @property int $id
 * @property int $user_id
 * @property int $bank_account_id
 * @property int $amount_kobo
 * @property string $status
 * @property string $reference
 * @property string|null $paystack_transfer_code
 * @property Carbon $requested_at
 * @property Carbon|null $approved_at
 * @property int|null $approved_by
 * @property Carbon|null $completed_at
 * @property string|null $failure_reason
 * @property string|null $ledger_transaction_id
 * @property string|null $reversal_transaction_id
 * @property array<array-key, mixed>|null $gateway_response
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read BankAccount $bankAccount
 * @property-read User $user
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereAmountKobo($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereApprovedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereApprovedBy($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereBankAccountId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereCompletedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereFailureReason($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereGatewayResponse($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereLedgerTransactionId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout wherePaystackTransferCode($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereReference($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereRequestedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereReversalTransactionId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereStatus($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Payout whereUserId($value)
 *
 * @mixin \Eloquent
 */
class Payout extends Model
{
    /** Above the auto-approve threshold: a human releases it. */
    public const PENDING_APPROVAL = 'pending_approval';

    public const QUEUED = 'queued';

    public const PROCESSING = 'processing';

    public const SUCCESS = 'success';

    public const FAILED = 'failed';

    public const REVERSED = 'reversed';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'requested_at' => 'datetime',
            'approved_at' => 'datetime',
            'completed_at' => 'datetime',
            'gateway_response' => 'array',
        ];
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** @return BelongsTo<BankAccount, $this> */
    public function bankAccount(): BelongsTo
    {
        return $this->belongsTo(BankAccount::class);
    }

    public function amount(): Money
    {
        return Money::fromKobo($this->amount_kobo);
    }

    /** Still in flight: the money has left the balance but not arrived. */
    public function isOpen(): bool
    {
        return in_array($this->status, [
            self::PENDING_APPROVAL,
            self::QUEUED,
            self::PROCESSING,
        ], true);
    }

    /** Money that never arrived and has been given back. */
    public function isRefunded(): bool
    {
        return in_array($this->status, [self::FAILED, self::REVERSED], true);
    }
}
