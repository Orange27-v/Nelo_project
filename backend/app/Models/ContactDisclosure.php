<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\MorphTo;
use Illuminate\Support\Carbon;

/**
 * Proof that a phone number was shared, with whom, and why it was lawful.
 *
 * Append-only, and never deleted — including when the account is erased. An
 * anonymised user keeps their disclosure rows because the question a regulator
 * asks is "who did you give this number to", and an empty answer is not the
 * same as a true one.
 *
 * @property int $id
 * @property string $subject_type
 * @property int $subject_id
 * @property string $recipient_type
 * @property int $recipient_id
 * @property int $connection_id
 * @property string $basis
 * @property Carbon $disclosed_at
 * @property Carbon|null $created_at
 * @property-read Connection $connection
 * @property-read Model|\Eloquent $recipient
 * @property-read Model|\Eloquent $subject
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereBasis($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereConnectionId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereDisclosedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereRecipientId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereRecipientType($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereSubjectId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ContactDisclosure whereSubjectType($value)
 *
 * @mixin \Eloquent
 */
class ContactDisclosure extends Model
{
    public const UPDATED_AT = null;

    public const BASIS_MUTUAL_SYNC = 'mutual_sync';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['disclosed_at' => 'datetime'];
    }

    /** Whose number it was. */
    public function subject(): MorphTo
    {
        return $this->morphTo();
    }

    /** Who received it. */
    public function recipient(): MorphTo
    {
        return $this->morphTo();
    }

    /** @return BelongsTo<Connection, $this> */
    public function connection(): BelongsTo
    {
        return $this->belongsTo(Connection::class);
    }
}
