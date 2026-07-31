<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppRequirement;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

/**
 * Publishing the update floor.
 *
 * The most consequential write in the back office: raising `min_build` stops
 * every install below it, and the people who would tell you it was a mistake
 * are behind the same gate. Hence admin-only, an allowlisted store URL, and a
 * refusal to set a soft nudge below the hard floor — a combination that would
 * ask somebody to update to a build they are already blocked for.
 */
final class AppVersionController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json([
            'data' => collect(AppRequirement::PLATFORMS)
                ->map(fn (string $platform) => $this->present(
                    AppRequirement::forPlatform($platform)
                ))
                ->all(),
        ]);
    }

    public function update(Request $request, string $platform): JsonResponse
    {
        if (! in_array($platform, AppRequirement::PLATFORMS, true)) {
            abort(404, 'There is no app for that platform.');
        }

        $data = $request->validate([
            // The switch. Off hides the modal entirely without discarding the
            // floor, so it can be put back without anybody having to remember
            // what it was.
            'is_active' => ['sometimes', 'boolean'],

            'min_build' => ['required', 'integer', 'min:0'],
            'latest_build' => ['nullable', 'integer', 'min:0'],
            'latest_version' => ['nullable', 'string', 'max:32'],
            'store_url' => ['nullable', 'string', 'max:2048'],
            'title' => ['nullable', 'string', 'max:120'],
            'message' => ['nullable', 'string', 'max:500'],
        ]);

        $this->guardStoreUrl($data['store_url'] ?? null);

        // A nudge below the floor would tell somebody to update to a build
        // that is itself blocked.
        if (isset($data['latest_build']) && $data['latest_build'] < $data['min_build']) {
            abort(422, 'The optional version cannot be older than the required one.');
        }

        $requirement = AppRequirement::updateOrCreate(
            ['platform' => $platform],
            $data,
        );

        // The public endpoint caches for a minute. Clearing it here is what
        // makes a block take effect the moment it is published rather than
        // whenever the cache happens to lapse.
        Cache::forget("app-requirement.{$platform}");

        return response()->json(['data' => $this->present($requirement)]);
    }

    /**
     * An update can only come from a store.
     *
     * This URL becomes a button on a screen nobody can dismiss. Left open, a
     * compromised admin account could funnel every customer to a page of its
     * choosing with no way back.
     */
    private function guardStoreUrl(?string $url): void
    {
        if ($url === null || $url === '') {
            return;
        }

        if (! AppRequirement::isStoreUrl($url)) {
            abort(422, 'The update link must point at Google Play or the App Store.');
        }
    }

    /** @return array<string, mixed> */
    private function present(AppRequirement $requirement): array
    {
        return [
            'platform' => $requirement->platform,

            // The stored values, not the published ones: the back office has
            // to show what the floor *is*, including while it is switched off.
            'is_active' => $requirement->is_active,
            'min_build' => $requirement->min_build,
            'latest_build' => $requirement->latest_build,
            'latest_version' => $requirement->latest_version,
            'store_url' => $requirement->store_url,
            'title' => $requirement->title,
            'message' => $requirement->message,
        ];
    }
}
