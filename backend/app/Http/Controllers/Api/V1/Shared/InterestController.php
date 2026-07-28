<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Http\Controllers\Controller;
use App\Models\Interest;
use Illuminate\Http\JsonResponse;

/**
 * The category vocabulary.
 *
 * Served rather than shipped in the app. A customer picks these to decide who
 * may reach them and a business picks them to decide who it wants to reach, and
 * both sides write back **slugs** — so a catalogue compiled into the app drifts
 * from the one the server validates against the moment a category is renamed.
 * The client's `interests.dart` had 211 entries against the server's 210,
 * including one duplicate, which is exactly that drift.
 *
 * Public: it is a list of shop categories, and it is needed on the signup
 * screens before a token exists.
 */
final class InterestController extends Controller
{
    public function index(): JsonResponse
    {
        $interests = Interest::query()
            ->where('is_active', true)
            ->orderBy('position')
            ->get(['slug', 'name', 'group']);

        return response()->json([
            'data' => $interests->map(fn (Interest $interest) => [
                'slug' => $interest->slug,
                'name' => $interest->name,
                'group' => $interest->group,
            ]),
            // Grouped as well as flat, because both pickers render section
            // headings and neither should have to regroup 210 rows itself.
            'groups' => $interests
                ->groupBy('group')
                ->map(fn ($rows) => $rows->pluck('slug'))
                ->toArray(),
        ]);
    }
}
