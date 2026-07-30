<?php

declare(strict_types=1);

namespace App\Models;

use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Notifications\DatabaseNotificationCollection;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\HasApiTokens;
use Laravel\Sanctum\PersonalAccessToken;

/**
 * A marketplace account, identified by its phone number.
 *
 * The same row backs both sides of the app: a customer is a user, and a
 * merchant is a user with a `business` attached. Administrators are not users
 * — they have their own table — so there is no role column here that could be
 * flipped into privilege.
 *
 * @property int $id
 * @property string $phone
 * @property Carbon|null $phone_verified_at
 * @property string|null $name
 * @property string|null $gender
 * @property Carbon|null $dob
 * @property string|null $bio
 * @property string|null $avatar_path
 * @property string|null $state
 * @property string|null $lga
 * @property string $active_profile
 * @property bool $allow_syncing
 * @property bool $pause_earnings
 * @property bool $contact_permission
 * @property bool $notification_permission
 * @property Carbon|null $last_active_at
 * @property Carbon|null $suspended_at
 * @property string|null $suspension_reason
 * @property Carbon|null $anonymised_at
 * @property string|null $remember_token
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 * @property-read Collection<int, BankAccount> $bankAccounts
 * @property-read int|null $bank_accounts_count
 * @property-read Business|null $business
 * @property-read Collection<int, Consent> $consents
 * @property-read int|null $consents_count
 * @property-read Collection<int, Interest> $interests
 * @property-read int|null $interests_count
 * @property-read DatabaseNotificationCollection<int, DatabaseNotification> $notifications
 * @property-read int|null $notifications_count
 * @property-read Collection<int, PersonalAccessToken> $tokens
 * @property-read int|null $tokens_count
 *
 * @method static \Database\Factories\UserFactory factory($count = null, $state = [])
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereActiveProfile($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereAllowSyncing($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereAnonymisedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereAvatarPath($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereBio($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereContactPermission($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereDob($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereGender($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereLastActiveAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereLga($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereName($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereNotificationPermission($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User wherePauseEarnings($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User wherePhone($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User wherePhoneVerifiedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereRememberToken($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereState($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereSuspendedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereSuspensionReason($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereUpdatedAt($value)
 *
 * @mixin \Eloquent
 */
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    public const PROFILE_CUSTOMER = 'customer';

    public const PROFILE_BUSINESS = 'business';

    protected $guarded = ['id'];

    protected $hidden = ['remember_token'];

    protected function casts(): array
    {
        return [
            'phone_verified_at' => 'datetime',
            'dob' => 'date',
            'last_active_at' => 'datetime',
            'suspended_at' => 'datetime',
            'anonymised_at' => 'datetime',
            'allow_syncing' => 'boolean',
            'pause_earnings' => 'boolean',
            'contact_permission' => 'boolean',
            'notification_permission' => 'boolean',
        ];
    }

    /** @return HasOne<Business, $this> */
    public function business(): HasOne
    {
        return $this->hasOne(Business::class);
    }

    /** @return BelongsToMany<Interest, $this> */
    public function interests(): BelongsToMany
    {
        return $this->belongsToMany(Interest::class);
    }

    /** @return HasMany<PushToken, $this> */
    public function pushTokens(): HasMany
    {
        return $this->hasMany(PushToken::class);
    }

    /** @return HasMany<Consent, $this> */
    public function consents(): HasMany
    {
        return $this->hasMany(Consent::class);
    }

    /** @return HasMany<BankAccount, $this> */
    public function bankAccounts(): HasMany
    {
        return $this->hasMany(BankAccount::class);
    }

    public function isSuspended(): bool
    {
        return $this->suspended_at !== null;
    }

    public function hasBusinessProfile(): bool
    {
        return $this->business()->exists();
    }

    /**
     * Whether this account may appear in a business lead search.
     *
     * Every one of these must hold. `allow_syncing` and `pause_earnings` are
     * the customer's own consent controls from Settings; without
     * `contact_permission` the device cannot complete a sync at all, so a
     * business would be paying to reach someone who physically cannot accept.
     */
    public function isReachable(): bool
    {
        return $this->allow_syncing
            && ! $this->pause_earnings
            && $this->contact_permission
            && ! $this->isSuspended()
            && $this->anonymised_at === null
            && $this->phone_verified_at !== null;
    }
}
