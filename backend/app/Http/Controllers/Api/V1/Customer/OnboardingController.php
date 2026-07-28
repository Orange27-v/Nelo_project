<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Identity\RecordConsent;
use App\Http\Controllers\Controller;
use App\Http\Requests\Onboarding\RecordConsentRequest;
use App\Http\Requests\Onboarding\UpdateInterestsRequest;
use App\Http\Requests\Onboarding\UpdateLocationRequest;
use App\Http\Requests\Onboarding\UpdatePermissionsRequest;
use App\Http\Requests\Onboarding\UpdateProfileRequest;
use App\Http\Requests\Onboarding\UpdateSettingsRequest;
use App\Http\Resources\SessionResource;
use App\Models\Interest;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * The customer signup funnel, one step per endpoint.
 *
 * Each step saves against an account that already exists, so the funnel is
 * resumable: `next_step` in the response is the server's answer to "what is
 * still missing", and the app follows it rather than tracking stages itself.
 */
final class OnboardingController extends Controller
{
    public function location(UpdateLocationRequest $request): JsonResponse
    {
        $request->user()->update($request->validated());

        return $this->session($request);
    }

    /**
     * The consent boundary, not a preference: only businesses in these
     * categories may ask to sync. Replacing the set is therefore a
     * withdrawal of reach as much as a grant of it, and `sync()` is right —
     * removing a category must actually remove it.
     */
    public function interests(UpdateInterestsRequest $request): JsonResponse
    {
        $ids = Interest::whereIn('slug', $request->array('interests'))
            ->where('is_active', true)
            ->pluck('id');

        $request->user()->interests()->sync($ids);

        return $this->session($request);
    }

    public function profile(UpdateProfileRequest $request): JsonResponse
    {
        $request->user()->update($request->validated());

        return $this->session($request);
    }

    public function consent(
        RecordConsentRequest $request,
        RecordConsent $recordConsent,
    ): JsonResponse {
        $recordConsent(
            $request->user(),
            $request->string('document_id')->toString(),
            $request->ip(),
            $request->userAgent(),
        );

        return $this->session($request);
    }

    /**
     * Device permissions, reported by the app after the OS prompt.
     *
     * Served from the SHARED routes rather than the customer group: these are
     * properties of the account and the device, and the merchant funnel
     * reaches this step already holding a business token.
     *
     * `contact_permission` is load-bearing rather than informational: without
     * it the device cannot write the contact that completes a sync, so the
     * account is held out of lead search entirely. A business must never pay
     * to reach someone who physically cannot accept.
     */
    public function permissions(UpdatePermissionsRequest $request): JsonResponse
    {
        $request->user()->update($request->validated());

        return $this->session($request);
    }

    /**
     * The customer's own reach controls, from Settings.
     *
     * These are consent, not preferences. With `allow_syncing` off the account
     * disappears from lead search entirely — see `User::isReachable()` — so
     * turning it off is a withdrawal that takes effect for every business at
     * once, and existing connections are left standing because breaking them
     * would forfeit rewards the customer already earned.
     *
     * `pause_earnings` stops new rewards opening without unsyncing anyone.
     */
    public function settings(UpdateSettingsRequest $request): JsonResponse
    {
        $request->user()->update($request->validated());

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
