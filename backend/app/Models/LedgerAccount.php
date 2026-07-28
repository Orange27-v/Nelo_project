<?php

declare(strict_types=1);

namespace App\Models;

use App\Domain\Ledger\AccountKind;
use App\Support\Money;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\MorphTo;
use Illuminate\Support\Carbon;

/**
 * One place money can sit, for one owner.
 *
 * `balance_kobo` is a cache of the account's entries, maintained inside the
 * same transaction that writes them. Never set it directly — PostTransaction
 * is the only thing allowed to move it.
 *
 * @property int $id
 * @property string|null $owner_type
 * @property int|null $owner_id
 * @property AccountKind $kind
 * @property int $balance_kobo
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Collection<int, LedgerEntry> $entries
 * @property-read int|null $entries_count
 * @property-read Model|\Eloquent|null $owner
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount whereBalanceKobo($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount whereKind($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount whereOwnerId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount whereOwnerType($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerAccount whereUpdatedAt($value)
 *
 * @mixin \Eloquent
 */
class LedgerAccount extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['kind' => AccountKind::class];
    }

    public function owner(): MorphTo
    {
        return $this->morphTo();
    }

    /** @return HasMany<LedgerEntry, $this> */
    public function entries(): HasMany
    {
        return $this->hasMany(LedgerEntry::class, 'account_id');
    }

    public function balance(): Money
    {
        return Money::fromKobo($this->balance_kobo);
    }

    /** Recomputed from the entries themselves, for reconciliation. */
    public function computedBalance(): Money
    {
        $credits = (int) $this->entries()->where('direction', 'credit')->sum('amount_kobo');
        $debits = (int) $this->entries()->where('direction', 'debit')->sum('amount_kobo');

        return Money::fromKobo($credits - $debits);
    }
}
