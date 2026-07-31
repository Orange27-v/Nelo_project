<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Http\Controllers\Controller;
use App\Models\Banner;
use Illuminate\Http\JsonResponse;

/**
 * The promotional slider on the customer home screen.
 *
 * These used to be three JPEGs compiled into the app, so changing a promotion
 * meant a release and a store review. Now the app asks, and an empty answer is
 * a perfectly ordinary one — the carousel collapses and the screen closes up
 * around it rather than reserving space for nothing.
 */
final class BannerController extends Controller
{
    public function __invoke(): JsonResponse
    {
        return response()->json([
            'data' => Banner::query()->visible()->get()->map(fn (Banner $banner) => [
                'id' => $banner->id,
                'title' => $banner->title,

                // A path, not a URL. See Banner::imagePath() — the device
                // reaches this server on a host the server does not know it
                // by, so the client joins this onto its own base URL.
                'image_path' => $banner->imagePath(),

                'link_url' => $banner->link_url,
            ])->all(),
        ]);
    }
}
