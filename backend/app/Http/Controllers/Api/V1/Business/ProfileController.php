<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Business;

use App\Http\Controllers\Controller;
use App\Http\Requests\Business\UpdateAudienceRequest;
use App\Http\Requests\Business\UpdateBusinessProfileRequest;
use App\Http\Resources\SessionResource;
use App\Models\Interest;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * A merchant editing their own profile and audience.
 *
 * Everything a merchant may change about themselves lives here. Note what is
 * absent: `verification_tier` and `verified_at`. Verification raises visibility
 * in Discover and in the story feed, so it is a commercial lever — a merchant
 * who could set their own tier would rank themselves to the top for free. It is
 * granted from the admin panel and nowhere else.
 */
final class ProfileController extends Controller
{
    public function update(UpdateBusinessProfileRequest $request): JsonResponse
    {
        $business = $request->user()->business;

        $business->update($request->validated());

        return $this->session($request);
    }

    /**
     * Who this business wants to reach.
     *
     * A replace, not an append: dropping a category has to actually narrow the
     * audience. A business with no categories reaches nobody, which is the
     * honest default — it has not said who it wants, so it does not get
     * everyone.
     */
    public function updateAudience(UpdateAudienceRequest $request): JsonResponse
    {
        $ids = Interest::whereIn('slug', $request->array('audience'))
            ->where('is_active', true)
            ->pluck('id');

        $request->user()->business->targetInterests()->sync($ids);

        return $this->session($request);
    }

    private function session(Request $request): JsonResponse
    {
        $user = $request->user()->fresh(['business', 'interests']);

        return response()->json(new SessionResource([
            'user' => $user,
            'token' => null,
            'profile' => $user->active_profile,
        ]));
    }
}
