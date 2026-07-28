<?php

declare(strict_types=1);

namespace App\Models;

use Database\Factories\BankAccountFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * Where a customer's payout lands.
 *
 * @property int $id
 * @property int $user_id
 * @property string $account_name
 * @property string $account_number
 * @property string $bank_name
 * @property string $bank_code
 * @property string|null $paystack_recipient_code
 * @property Carbon|null $resolved_at
 * @property bool $is_default
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read User $user
 *
 * @method static \Database\Factories\BankAccountFactory factory($count = null, $state = [])
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereAccountName($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereAccountNumber($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereBankCode($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereBankName($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereIsDefault($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount wherePaystackRecipientCode($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereResolvedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|BankAccount whereUserId($value)
 *
 * @mixin \Eloquent
 */
class BankAccount extends Model
{
    /** @use HasFactory<BankAccountFactory> */
    use HasFactory;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'resolved_at' => 'datetime',
            'is_default' => 'boolean',
        ];
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** Last four digits, matching `BankAccount.maskedNumber` on the client. */
    public function maskedNumber(): string
    {
        return strlen($this->account_number) < 4
            ? $this->account_number
            : '••••'.substr($this->account_number, -4);
    }

    /**
     * Whether this account can receive a transfer.
     *
     * Unresolved means the name was never confirmed against the bank, and a
     * transfer to an unconfirmed account is how money reaches a stranger.
     */
    public function isPayable(): bool
    {
        return $this->resolved_at !== null
            && $this->paystack_recipient_code !== null;
    }
}
