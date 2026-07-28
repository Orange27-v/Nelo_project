<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\MorphTo;
use Illuminate\Support\Carbon;

/**
 * One balanced movement of money.
 *
 * @property string $id
 * @property string $type
 * @property string $idempotency_key
 * @property string|null $reference_type
 * @property int|null $reference_id
 * @property array<array-key, mixed>|null $metadata
 * @property Carbon $created_at
 * @property-read Collection<int, LedgerEntry> $entries
 * @property-read int|null $entries_count
 * @property-read Model|\Eloquent|null $reference
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction whereIdempotencyKey($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction whereMetadata($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction whereReferenceId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction whereReferenceType($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|LedgerTransaction whereType($value)
 *
 * @mixin \Eloquent
 */
class LedgerTransaction extends Model
{
    use HasUuids;

    public const UPDATED_AT = null;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'metadata' => 'array',
            'created_at' => 'datetime',
        ];
    }

    /** @return HasMany<LedgerEntry, $this> */
    public function entries(): HasMany
    {
        return $this->hasMany(LedgerEntry::class, 'transaction_id');
    }

    public function reference(): MorphTo
    {
        return $this->morphTo();
    }

    /** True when the debits equal the credits, which they always must. */
    public function balances(): bool
    {
        $entries = $this->entries;

        return $entries->where('direction', 'debit')->sum('amount_kobo')
            === $entries->where('direction', 'credit')->sum('amount_kobo');
    }
}
