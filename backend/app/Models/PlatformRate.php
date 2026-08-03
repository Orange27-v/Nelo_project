<?php

declare(strict_types=1);

namespace App\Models;

use App\Support\Money;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * The commercial terms of the sync product, settable without a deploy.
 *
 * The counterpart to ViewRate, and deliberately the same shape: one row,
 * defaults spelled out in the model as well as the migration, and a
 * `current()` that works on a host where nobody has ever opened the back
 * office.
 *
 * What this does NOT change is when a reward is worth what. OpenReward
 * snapshots `sync_price_kobo` onto every `rewards` row as it is opened, so
 * moving a number here prices the next connection and never revalues one that
 * already exists. That is the same property FundCampaign gives campaigns, and
 * it is what makes a rate editable at all — without it, an administrator
 * changing a price would silently rewrite what businesses had already agreed.
 *
 * @property int $id
 * @property int $sync_price_kobo
 * @property int $reward_kobo
 * @property int $platform_fee_kobo
 * @property int $clearance_days
 * @property int $withdrawal_min_kobo
 * @property int $withdrawal_max_kobo
 * @property int $withdrawal_daily_max_kobo
 * @property int $auto_approve_below_kobo
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 *
 * @mixin \Eloquent
 */
class PlatformRate extends Model
{
    /**
     * What the terms are before anybody has set them.
     *
     * These restate config/nelo.php, and RulesConfigTest asserts they still
     * agree with it. Spelled out here as well as in the migration for the same
     * reason ViewRate does it: a column default only applies to an INSERT, and
     * an unsaved model full of nulls would be a 500 on every sync on a host
     * where an administrator has never opened the back office.
     */
    public const DEFAULTS = [
        'sync_price_kobo' => 3_600,
        'reward_kobo' => 2_500,
        'platform_fee_kobo' => 1_100,
        'clearance_days' => 5,
        'withdrawal_min_kobo' => 50_000,
        'withdrawal_max_kobo' => 3_000_000,
        'withdrawal_daily_max_kobo' => 6_000_000,
        'auto_approve_below_kobo' => 1_000_000,
    ];

    /** Cleared by the controller on every write. */
    public const CACHE_KEY = 'platform-rates';

    protected $fillable = [
        'sync_price_kobo',
        'reward_kobo',
        'platform_fee_kobo',
        'clearance_days',
        'withdrawal_min_kobo',
        'withdrawal_max_kobo',
        'withdrawal_daily_max_kobo',
        'auto_approve_below_kobo',
    ];

    protected function casts(): array
    {
        return [
            'sync_price_kobo' => 'integer',
            'reward_kobo' => 'integer',
            'platform_fee_kobo' => 'integer',
            'clearance_days' => 'integer',
            'withdrawal_min_kobo' => 'integer',
            'withdrawal_max_kobo' => 'integer',
            'withdrawal_daily_max_kobo' => 'integer',
            'auto_approve_below_kobo' => 'integer',
        ];
    }

    /**
     * The terms in force.
     *
     * Read on every sync and every withdrawal, so it is cached. The controller
     * forgets the key on write; nothing else may write this table.
     */
    public static function current(): self
    {
        return static::query()->orderBy('id')->first() ?? new self(self::DEFAULTS);
    }

    /** What a business pays for one connection that holds. */
    public function syncPrice(): Money
    {
        return Money::fromKobo($this->sync_price_kobo);
    }

    /** What the customer earns from it. */
    public function reward(): Money
    {
        return Money::fromKobo($this->reward_kobo);
    }

    /** What Nelo keeps. */
    public function platformFee(): Money
    {
        return Money::fromKobo($this->platform_fee_kobo);
    }

    /**
     * Whether the split accounts for the whole price.
     *
     * config/nelo.php is explicit about why: "a gap here is money that exists
     * on one side of the ledger and not the other". Checked on save rather
     * than trusted.
     */
    public function splitIsExhaustive(): bool
    {
        return $this->sync_price_kobo === $this->reward_kobo + $this->platform_fee_kobo;
    }

    public function withdrawalMinimum(): Money
    {
        return Money::fromKobo($this->withdrawal_min_kobo);
    }

    public function withdrawalMaximum(): Money
    {
        return Money::fromKobo($this->withdrawal_max_kobo);
    }

    public function withdrawalDailyMaximum(): Money
    {
        return Money::fromKobo($this->withdrawal_daily_max_kobo);
    }

    /** Above this, a payout waits for a human. */
    public function autoApproveBelow(): Money
    {
        return Money::fromKobo($this->auto_approve_below_kobo);
    }
}
