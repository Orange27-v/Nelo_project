<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Carbon;

/**
 * A report against a connection, awaiting a human.
 *
 * @property int $id
 * @property int $connection_id
 * @property int $reported_by
 * @property string $reporter_side
 * @property string $reason
 * @property string|null $detail
 * @property string $status
 * @property Carbon|null $resolved_at
 * @property string|null $resolution_note
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Connection $connection
 * @property-read User $reporter
 *
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereConnectionId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereDetail($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereReason($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereReportedBy($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereReporterSide($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereResolutionNote($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereResolvedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereStatus($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ConnectionFlag whereUpdatedAt($value)
 *
 * @mixin \Eloquent
 */
class ConnectionFlag extends Model
{
    public const OPEN = 'open';

    public const UPHELD = 'upheld';

    public const DISMISSED = 'dismissed';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['resolved_at' => 'datetime'];
    }

    /** @return BelongsTo<Connection, $this> */
    public function connection(): BelongsTo
    {
        return $this->belongsTo(Connection::class);
    }

    /** @return BelongsTo<User, $this> */
    public function reporter(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reported_by');
    }
}
