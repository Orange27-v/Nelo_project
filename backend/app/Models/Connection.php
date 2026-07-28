<?php

declare(strict_types=1);

namespace App\Models;

use App\Domain\Rewards\ConnectionBreak;
use Database\Factories\ConnectionFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Carbon;

/**
 * A mutual sync between a business and a customer.
 *
 * What a business actually buys. Note that breaking a connection does not
 * necessarily end its reward — see ConnectionBreak::forfeitsReward().
 *
 * @property int $id
 * @property int $business_id
 * @property int $user_id
 * @property string $status
 * @property Carbon $synced_at
 * @property Carbon|null $broken_at
 * @property ConnectionBreak|null $break_reason
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Business $business
 * @property-read Reward|null $reward
 * @property-read User $user
 *
 * @method static \Database\Factories\ConnectionFactory factory($count = null, $state = [])
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereBreakReason($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereBrokenAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereBusinessId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereStatus($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereSyncedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Connection whereUserId($value)
 *
 * @mixin \Eloquent
 */
class Connection extends Model
{
    /** @use HasFactory<ConnectionFactory> */
    use HasFactory;

    public const ACTIVE = 'active';

    public const BROKEN = 'broken';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'break_reason' => ConnectionBreak::class,
            'synced_at' => 'datetime',
            'broken_at' => 'datetime',
        ];
    }

    /** @return BelongsTo<Business, $this> */
    public function business(): BelongsTo
    {
        return $this->belongsTo(Business::class);
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** @return HasOne<Reward, $this> */
    public function reward(): HasOne
    {
        return $this->hasOne(Reward::class);
    }

    public function isActive(): bool
    {
        return $this->status === self::ACTIVE;
    }
}
