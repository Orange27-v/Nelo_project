<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * An NDPA data-subject request: give me my data, or erase me.
 *
 * @property int $id
 * @property int $user_id
 * @property string $kind
 * @property string $status
 * @property Carbon $requested_at
 * @property Carbon|null $completed_at
 * @property string|null $refusal_reason
 * @property string|null $export_path
 * @property Carbon|null $export_expires_at
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read User $user
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereCompletedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereExportExpiresAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereExportPath($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereKind($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereRefusalReason($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereRequestedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereStatus($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|DataRequest whereUserId($value)
 *
 * @mixin \Eloquent
 */
class DataRequest extends Model
{
    public const EXPORT = 'export';

    public const ERASURE = 'erasure';

    public const PENDING = 'pending';

    public const COMPLETED = 'completed';

    public const REFUSED = 'refused';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'requested_at' => 'datetime',
            'completed_at' => 'datetime',
            'export_expires_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
