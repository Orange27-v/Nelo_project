<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Domain\Identity\RecordConsent;
use App\Http\Controllers\Controller;
use App\Http\Requests\Onboarding\CreateBusinessProfileRequest;
use App\Http\Resources\SessionResource;
use App\Models\Interest;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

/**
 * Attach a business profile to an existing account.
 *
 * Deliberately on the shared routes rather than the business ones: a merchant
 * signing up has a customer token and no business profile yet, so requiring a
 * business token here would be a door that can only be opened from inside.
 */
final class BusinessProfileController extends Controller
{
    public function store(
        CreateBusinessProfileRequest $request,
        RecordConsent $recordConsent,
    ): JsonResponse {
        /** @var User $user */
        $user = $request->user();

        if ($user->hasBusinessProfile()) {
            return response()->json([
                'error' => 'business_profile_exists',
                'message' => 'This account already has a business profile.',
            ], 409);
        }

        DB::transaction(function () use ($user, $request, $recordConsent) {
            $business = $user->business()->create($request->safe()->except('audience'));

            if ($request->has('audience')) {
                $business->targetInterests()->sync(
                    Interest::whereIn('slug', $request->array('audience'))
                        ->where('is_active', true)
                        ->pluck('id')
                );
            }

            // The merchant terms are a different bargain from the customer
            // ones — they agree to pay per sync — so they are consented to
            // separately and recorded under their own document id.
            $recordConsent(
                $user,
                'terms.business',
                $request->ip(),
                $request->userAgent(),
            );
        });

        // A new token, scoped to the business profile. The customer token
        // stays valid for the customer side; switching is explicit.
        $user->forceFill(['active_profile' => User::PROFILE_BUSINESS])->save();

        $token = $user->createToken(
            $request->string('device_name')->toString() ?: 'mobile',
            ['profile:'.User::PROFILE_BUSINESS],
        );

        return response()->json(new SessionResource([
            'user' => $user->fresh(['business', 'interests']),
            'token' => $token->plainTextToken,
            'profile' => User::PROFILE_BUSINESS,
        ]), 201);
    }
}
