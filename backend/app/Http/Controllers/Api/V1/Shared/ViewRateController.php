<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Http\Controllers\Api\V1\Admin\ViewRateController as AdminViewRateController;
use App\Http\Controllers\Controller;
use App\Models\ViewRate;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;

/**
 * What a story view pays, for the app to display.
 *
 * The sync reward is a constant the app ships (`kSyncRewardAmount`), and a test
 * parses the Dart file to assert the two sides agree. That cannot work here:
 * these rates move from the back office between releases, so the app has to ask
 * rather than know. Display only — the server recomputes every figure when it
 * actually pays, and never trusts what the client believed.
 *
 * Cached for a minute, like the update gate: an administrator changing a rate
 * wants it live now, not whenever a long cache lapses.
 */
final class ViewRateController extends Controller
{
    private const CACHE_SECONDS = 60;

    public function __invoke(): JsonResponse
    {
        $published = Cache::remember(
            AdminViewRateController::CACHE_KEY,
            self::CACHE_SECONDS,
            fn () => ViewRate::current()->published(),
        );

        return response()->json(['data' => $published]);
    }
}
