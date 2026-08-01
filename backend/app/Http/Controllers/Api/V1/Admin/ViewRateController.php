<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\ViewRate;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

/**
 * Setting what a story view pays.
 *
 * Every campaign already running keeps the rate it was funded at — the numbers
 * here are snapshotted onto a campaign when its budget is placed, so moving
 * them changes what the *next* campaign costs and never rewrites what a
 * business already agreed to.
 */
final class ViewRateController extends Controller
{
    public const CACHE_KEY = 'view-rates';

    public function show(): JsonResponse
    {
        return response()->json(['data' => $this->present(ViewRate::current())]);
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'is_active' => ['sometimes', 'boolean'],

            // Bounded well below anything sane. An extra zero on the reward is
            // the back office paying out ten times what it meant to, on every
            // view, until somebody notices.
            'reward_kobo' => ['required', 'integer', 'min:1', 'max:10000'],
            'platform_fee_kobo' => ['required', 'integer', 'min:0', 'max:10000'],

            'qualify_percent' => ['required', 'integer', 'min:1', 'max:100'],
            'qualify_floor_seconds' => ['required', 'integer', 'min:1', 'max:600'],
            'qualify_ceiling_seconds' => ['required', 'integer', 'min:1', 'max:3600'],

            'daily_reward_cap_kobo' => ['required', 'integer', 'min:0'],
            'clearance_days' => ['required', 'integer', 'min:0', 'max:90'],
        ]);

        // A floor above the ceiling has no meaning, and the clamp would quietly
        // resolve it by always returning the floor.
        if ($data['qualify_floor_seconds'] > $data['qualify_ceiling_seconds']) {
            abort(422, 'The shortest watch cannot be longer than the longest.');
        }

        $rate = ViewRate::current();

        $rate->exists
            ? $rate->update($data)
            : $rate = ViewRate::create($data);

        Cache::forget(self::CACHE_KEY);

        return response()->json(['data' => $this->present($rate)]);
    }

    /** @return array<string, mixed> */
    private function present(ViewRate $rate): array
    {
        return [
            // The stored values, not the published ones: the back office has to
            // show what the rate *is*, including while it is switched off.
            'is_active' => $rate->is_active,
            'reward_kobo' => $rate->reward_kobo,
            'platform_fee_kobo' => $rate->platform_fee_kobo,

            // Derived, so the back office sees the same sum the ledger will.
            'charge_kobo' => $rate->charge()->kobo,

            'qualify_percent' => $rate->qualify_percent,
            'qualify_floor_seconds' => $rate->qualify_floor_seconds,
            'qualify_ceiling_seconds' => $rate->qualify_ceiling_seconds,
            'daily_reward_cap_kobo' => $rate->daily_reward_cap_kobo,
            'clearance_days' => $rate->clearance_days,

            // What the rule actually means, at the lengths that matter. A
            // percentage is hard to reason about; "a 90-minute video pays after
            // five minutes" is not.
            'examples' => collect([6, 30, 60, 600, 5400])
                ->mapWithKeys(fn (int $seconds) => [
                    $seconds => $rate->qualifyingSeconds($seconds),
                ])
                ->all(),
        ];
    }
}
