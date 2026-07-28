<?php

declare(strict_types=1);

namespace App\Models;

use Database\Factories\ConsentFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * A recorded acceptance of one legal document at one version.
 *
 * This is the row you would rely on in a dispute or an NDPA enquiry, so it is
 * append-only: withdrawing consent writes `withdrawn_at`, it never deletes
 * the evidence that consent was once given.
 *
 * @property int $id
 * @property int $user_id
 * @property string $document_id
 * @property string $version
 * @property string $audience
 * @property Carbon $accepted_at
 * @property Carbon|null $withdrawn_at
 * @property string|null $ip_address
 * @property string|null $user_agent
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read User $user
 *
 * @method static \Database\Factories\ConsentFactory factory($count = null, $state = [])
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereAcceptedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereAudience($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereDocumentId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereIpAddress($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereUserAgent($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereUserId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereVersion($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Consent whereWithdrawnAt($value)
 *
 * @mixin \Eloquent
 */
class Consent extends Model
{
    /** @use HasFactory<ConsentFactory> */
    use HasFactory;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'accepted_at' => 'datetime',
            'withdrawn_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function isActive(): bool
    {
        return $this->withdrawn_at === null;
    }
}
