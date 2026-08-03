<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Admin;
use App\Models\PlatformRate;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

/**
 * Setting what a connection costs.
 *
 * The sibling of ViewRateController, and the same guarantee applies: every
 * reward already opened keeps the price it was opened at, because OpenReward
 * snapshots `sync_price_kobo` onto the row. Moving these numbers prices the
 * next connection and never rewrites one a business already agreed to.
 *
 * Owner-only. The story-view rate is a lever over a product; this is a lever
 * over the entire marketplace's economics and the terms customers were shown.
 */
final class PlatformRateController extends Controller
{
    public function show(): JsonResponse
    {
        return response()->json(['data' => $this->present(PlatformRate::current())]);
    }

    public function update(Request $request, Admin $admin): JsonResponse
    {
        abort_unless($admin->isOwner(), 403, 'Only an owner may set the sync price.');

        $data = $request->validate([
            /*
             * Bounded well above the current ₦36 but nowhere near an accident.
             * An extra zero on the reward is the platform paying ten times what
             * it meant to on every connection, until somebody notices.
             */
            'sync_price_kobo' => ['required', 'integer', 'min:1', 'max:1000000'],
            'reward_kobo' => ['required', 'integer', 'min:0', 'max:1000000'],
            'platform_fee_kobo' => ['required', 'integer', 'min:0', 'max:1000000'],

            'clearance_days' => ['required', 'integer', 'min:0', 'max:90'],

            'withdrawal_min_kobo' => ['required', 'integer', 'min:1'],
            'withdrawal_max_kobo' => ['required', 'integer', 'min:1'],
            'withdrawal_daily_max_kobo' => ['required', 'integer', 'min:1'],
            'auto_approve_below_kobo' => ['required', 'integer', 'min:0'],
        ]);

        $rate = PlatformRate::current();
        $rate->fill($data);

        /*
         * The split has to account for the whole price. config/nelo.php is
         * explicit about why: "a gap here is money that exists on one side of
         * the ledger and not the other". A test asserts it for the defaults;
         * this asserts it for everything an administrator types.
         */
        if (! $rate->splitIsExhaustive()) {
            abort(422, 'The reward and the platform fee must add up to the sync price.');
        }

        if ($rate->withdrawal_min_kobo > $rate->withdrawal_max_kobo) {
            abort(422, 'The smallest withdrawal cannot be larger than the largest.');
        }

        if ($rate->withdrawal_max_kobo > $rate->withdrawal_daily_max_kobo) {
            abort(422, 'A single withdrawal cannot exceed the daily limit.');
        }

        $rate->save();

        Cache::forget(PlatformRate::CACHE_KEY);

        activity()->causedBy($admin)->performedOn($rate)
            ->withProperties($data)->log('platform_rates.updated');

        return response()->json(['data' => $this->present($rate)]);
    }

    /** @return array<string, mixed> */
    private function present(PlatformRate $rate): array
    {
        return [
            'sync_price_kobo' => $rate->sync_price_kobo,
            'reward_kobo' => $rate->reward_kobo,
            'platform_fee_kobo' => $rate->platform_fee_kobo,
            'clearance_days' => $rate->clearance_days,

            'withdrawal_min_kobo' => $rate->withdrawal_min_kobo,
            'withdrawal_max_kobo' => $rate->withdrawal_max_kobo,
            'withdrawal_daily_max_kobo' => $rate->withdrawal_daily_max_kobo,
            'auto_approve_below_kobo' => $rate->auto_approve_below_kobo,

            /*
             * Two things the dashboard has to say out loud next to the form,
             * rather than leaving an administrator to know them.
             *
             * The clearance window is the one field here that is not just a
             * price: the handbook defines the Verification Period without a
             * number, so moving the money is a commercial decision but moving
             * this changes when a reward forfeits — a rule people accepted.
             * See relationship_rules.md R2.
             */
            'clearance_days_is_a_term' => true,

            // The site and the app both state the reward figure publicly.
            // Changing it here makes them wrong until they are updated.
            'published_in' => [
                'website/src/lib/constants.ts',
                'nelo/lib/config/constants.dart',
            ],
        ];
    }
}
