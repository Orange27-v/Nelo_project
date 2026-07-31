<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Http\Controllers\Controller;
use App\Models\AppRequirement;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

/**
 * The oldest build of the app still allowed to run.
 *
 * Public, and it has to be. A build that is too old must be stoppable before
 * anybody signs in, and an endpoint behind auth could end up unreachable to
 * exactly the app it is meant to stop. There is nothing in the response to
 * protect either — it is the same answer for every device on the platform.
 *
 * Cached for a minute rather than a day, unlike the bank list: an
 * administrator publishing a block is doing it because something is wrong now,
 * and a day-long cache would make the lever useless.
 */
final class AppVersionController extends Controller
{
    private const CACHE_SECONDS = 60;

    public function __invoke(Request $request): JsonResponse
    {
        $data = $request->validate([
            'platform' => ['required', 'string', 'in:'.implode(',', AppRequirement::PLATFORMS)],
        ]);

        $platform = $data['platform'];

        /*
         * A plain array is cached, never the model.
         *
         * A serialised Eloquent model comes back from a file or database cache
         * store as __PHP_Incomplete_Class when the class was not loaded before
         * unserialize() ran, and every property access on it then fatals. The
         * test suite cannot catch this on its own — the array driver holds
         * objects in memory and never serialises anything — so the rule is to
         * put nothing but primitives in here.
         */
        $payload = Cache::remember(
            "app-requirement.{$platform}",
            now()->addSeconds(self::CACHE_SECONDS),
            // published() applies the on/off switch: a row that is switched
            // off answers a floor of zero and no newest build, so the app
            // shows nothing at all, while the configured numbers stay on the
            // row ready to be switched back on.
            fn (): array => AppRequirement::forPlatform($platform)->published(),
        );

        return response()->json(['platform' => $platform] + $payload);
    }
}
