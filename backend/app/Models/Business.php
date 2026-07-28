<?php

declare(strict_types=1);

namespace App\Models;

use Database\Factories\BusinessFactory;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Support\Carbon;

/**
 * The merchant side of an account: the paying side of the marketplace.
 *
 * @property int $id
 * @property int $user_id
 * @property string $name
 * @property string $category
 * @property string|null $tagline
 * @property string|null $description
 * @property string|null $email
 * @property string|null $phone
 * @property string|null $address
 * @property string|null $state
 * @property string|null $lga
 * @property string|null $logo_path
 * @property array<array-key, mixed>|null $working_hours
 * @property string $verification_tier
 * @property Carbon|null $verified_at
 * @property bool $allow_business_sync
 * @property Carbon|null $suspended_at
 * @property string|null $suspension_reason
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Collection<int, Interest> $targetInterests
 * @property-read int|null $target_interests_count
 * @property-read User $user
 *
 * @method static \Database\Factories\BusinessFactory factory($count = null, $state = [])
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereAddress($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereAllowBusinessSync($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereCategory($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereDescription($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereEmail($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereLga($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereLogoPath($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereName($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business wherePhone($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereState($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereSuspendedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereSuspensionReason($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereTagline($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereUserId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereVerificationTier($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereVerifiedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Business whereWorkingHours($value)
 *
 * @mixin \Eloquent
 */
class Business extends Model
{
    /** @use HasFactory<BusinessFactory> */
    use HasFactory;

    public const TIER_NONE = 'none';

    public const TIER_VERIFIED = 'verified';

    public const TIER_GOLD = 'gold';

    public const TIER_PRO = 'pro';

    public const TIER_ENTERPRISE = 'enterprise';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'working_hours' => 'array',
            'verified_at' => 'datetime',
            'suspended_at' => 'datetime',
            'allow_business_sync' => 'boolean',
        ];
    }

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** Categories this business wants to reach. */
    /** @return BelongsToMany<Interest, $this> */
    public function targetInterests(): BelongsToMany
    {
        return $this->belongsToMany(Interest::class);
    }

    public function isSuspended(): bool
    {
        return $this->suspended_at !== null;
    }

    public function isVerified(): bool
    {
        return $this->verified_at !== null
            && $this->verification_tier !== self::TIER_NONE;
    }
}
