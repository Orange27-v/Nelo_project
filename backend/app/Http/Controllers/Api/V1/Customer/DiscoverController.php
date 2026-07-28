<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Discovery\CustomerFeed;
use App\Http\Controllers\Controller;
use App\Http\Requests\Sync\SearchLeadsRequest;
use App\Http\Resources\BusinessCardResource;
use Illuminate\Http\JsonResponse;

final class DiscoverController extends Controller
{
    /** Businesses in the categories this customer chose, and only those. */
    public function index(SearchLeadsRequest $request, CustomerFeed $feed): JsonResponse
    {
        $businesses = $feed(
            user: $request->user(),
            filters: $request->validated(),
            perPage: (int) $request->integer('per_page', 20),
        );

        return BusinessCardResource::collection($businesses)->response();
    }
}
