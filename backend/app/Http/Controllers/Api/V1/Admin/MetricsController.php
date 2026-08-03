<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Domain\Reporting\PlatformMetrics;
use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * The overview screen's numbers.
 *
 * Read-only and available to every role, including support — knowing how many
 * payouts are waiting is not a privilege, and gating it would only mean the
 * person answering tickets has to ask someone else what the queue looks like.
 */
final class MetricsController extends Controller
{
    public function __invoke(Request $request, PlatformMetrics $metrics): JsonResponse
    {
        return response()->json([
            'data' => $metrics($request->integer('period', 30)),
        ]);
    }
}
