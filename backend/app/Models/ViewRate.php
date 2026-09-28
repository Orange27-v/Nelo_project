<?php

declare(strict_types=1);

namespace App\Models;

use App\Support\Money;
use Illuminate\Database\Eloquent\Model;

/**
 * What a qualified story view pays, and what it takes to earn one.
 *
 * The sync price lives in `config/nelo.php` and moves only on a deploy. These
 * move from the back office, because the rate on an advertising product is a
 * commercial lever that gets tuned against what campaigns are actually
 * spending — waiting for a release to change it is the wrong shape.
 *
 * @property int $id
 * @property bool $is_active
 * @property int $reward_kobo
 * @property int $platform_fee_kobo
 * @property int $qualify_percent
 * @property int $qualify_floor_seconds
 * @property int $qualify_ceiling_seconds
 * @property int $daily_reward_cap_kobo
 * @property int $clearance_days
 *
 * @mixin \Eloquent
 */
class ViewRate extends Model
{
    /**
     * What the rates are before anybody has set them.
     *
     * Spelled out here as well as in the migration, and they have to agree. A
     * column default only applies to an INSERT — an unsaved model has nulls,
     * and `charge()` on nulls is a 500 on every story upload on a host where an
     * administrator has never opened the back office.
     */
    public const DEFAULTS = [
        'is_active' => false,
        'reward_kobo' => 200,
        'platform_fee_kobo' => 100,
        'qualify_percent' => 100,
        'qualify_floor_seconds' => 3,
        'qualify_ceiling_seconds' => 300,
        'daily_reward_cap_kobo' => 20_000,
        'clearance_days' => 5,
    ];

    protected $fillable = [
        'is_active',
        'reward_kobo',
        'platform_fee_kobo',
        'qualify_percent',
        'qualify_floor_seconds',
        'qualify_ceiling_seconds',
        'daily_reward_cap_kobo',
        'clearance_days',
    ];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
            'reward_kobo' => 'integer',
            'platform_fee_kobo' => 'integer',
            'qualify_percent' => 'integer',
            'qualify_floor_seconds' => 'integer',
            'qualify_ceiling_seconds' => 'integer',
            'daily_reward_cap_kobo' => 'integer',
            'clearance_days' => 'integer',
        ];
    }

    /**
     * The rates in force.
     *
     * A host where nobody has configured this gets the column defaults with the
     * mechanic switched off — nothing pays out, which is the honest answer when
     * an administrator has never touched it.
     */
    public static function current(): self
    {
        return static::query()->orderBy('id')->first() ?? new self(self::DEFAULTS);
    }

    /** What the user earns from one qualified view. */
    public function reward(): Money
    {
        return Money::fromKobo($this->reward_kobo);
    }

    /** What Nelo keeps from one qualified view. */
    public function platformFee(): Money
    {
        return Money::fromKobo($this->platform_fee_kobo);
    }

    /**
     * What the business pays for one qualified view.
     *
     * Always the sum, never a stored number. The two parts are what an
     * administrator sets; this is arithmetic, so it cannot drift away from
     * them.
     */
    public function charge(): Money
    {
        return $this->reward()->plus($this->platformFee());
    }

    public function dailyRewardCap(): Money
    {
        return Money::fromKobo($this->daily_reward_cap_kobo);
    }

    /**
     * Seconds of a story that must be watched before it pays.
     *
     * A share of the running time, clamped at both ends. The ceiling is what
     * makes long video possible: half of a 90-minute video is 45 minutes, and
     * nobody watches 45 minutes for ₦1, so the requirement tops out — five
     * minutes by default, however long the video runs. The floor stops a
     * four-second image paying out on a scroll-past.
     *
     * Integer arithmetic throughout. This decides what gets paid.
     */
    public function qualifyingSeconds(int $durationSeconds): int
    {
        $share = intdiv(max($durationSeconds, 0) * $this->qualify_percent, 100);

        return max(
            $this->qualify_floor_seconds,
            min($share, $this->qualify_ceiling_seconds),
        );
    }

    /**
     * What the app is told.
     *
     * Switched off answers a reward of zero, so a client that has not been
     * updated shows "no reward" rather than promising money the server will
     * not pay.
     *
     * @return array<string, mixed>
     */
    public function published(): array
    {
        return [
            'is_active' => $this->is_active,
            'reward_kobo' => $this->is_active ? $this->reward_kobo : 0,
            'charge_kobo' => $this->is_active ? $this->charge()->kobo : 0,
            'qualify_percent' => $this->qualify_percent,
            'qualify_floor_seconds' => $this->qualify_floor_seconds,
            'qualify_ceiling_seconds' => $this->qualify_ceiling_seconds,
            'daily_reward_cap_kobo' => $this->daily_reward_cap_kobo,
            'clearance_days' => $this->clearance_days,
        ];
    }
}
