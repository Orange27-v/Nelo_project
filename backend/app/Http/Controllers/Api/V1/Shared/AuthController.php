<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Shared;

use App\Domain\Identity\RequestOtp;
use App\Domain\Identity\VerifyOtp;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\RequestOtpRequest;
use App\Http\Requests\Auth\VerifyOtpRequest;
use App\Http\Resources\SessionResource;
use App\Models\User;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class AuthController extends Controller
{
    /**
     * Send a code. Rate limits live in the action, not here, so they hold
     * however the endpoint is reached.
     */
    public function requestOtp(RequestOtpRequest $request, RequestOtp $requestOtp): JsonResponse
    {
        $phone = PhoneNumber::parse($request->string('phone')->toString());

        $challenge = $requestOtp(
            $phone,
            $request->string('purpose')->toString(),
            $request->ip(),
        );

        return response()->json([
            'sent_to' => $phone->masked(),
            'expires_at' => $challenge->expires_at->toIso8601String(),
            'resend_in' => (int) config('nelo.otp.resend_cooldown_seconds'),
        ], 202);
    }

    /**
     * Verify a code and issue a session.
     *
     * The token is minted for one profile. A brand new account has no
     * business profile yet, so it always starts as a customer; the business
     * funnel attaches a profile and re-issues.
     */
    public function verifyOtp(VerifyOtpRequest $request, VerifyOtp $verifyOtp): JsonResponse
    {
        $user = $verifyOtp(
            PhoneNumber::parse($request->string('phone')->toString()),
            $request->string('code')->toString(),
        );

        $profile = $request->string('profile')->toString() ?: User::PROFILE_CUSTOMER;

        if ($profile === User::PROFILE_BUSINESS && ! $user->hasBusinessProfile()) {
            $profile = User::PROFILE_CUSTOMER;
        }

        return response()->json(
            new SessionResource($this->issueToken($user, $profile, $request)),
            $user->wasRecentlyCreated ? 201 : 200,
        );
    }

    /** The current account, however far through the funnel it is. */
    public function session(Request $request): JsonResponse
    {
        return response()->json(
            new SessionResource([
                'user' => $request->user()->load(['business', 'interests']),
                'token' => null,
                'profile' => $request->user()->active_profile,
            ])
        );
    }

    /**
     * Swap the active profile.
     *
     * Issues a new token and revokes the old one rather than adding an
     * ability to it — a token that gains reach over time is a token that
     * outlives the reason it was granted.
     */
    public function switchProfile(Request $request): JsonResponse
    {
        $user = $request->user();

        $target = $user->active_profile === User::PROFILE_BUSINESS
            ? User::PROFILE_CUSTOMER
            : User::PROFILE_BUSINESS;

        if ($target === User::PROFILE_BUSINESS && ! $user->hasBusinessProfile()) {
            return response()->json([
                'error' => 'no_business_profile',
                'message' => 'Set up a business profile before switching.',
            ], 409);
        }

        $request->user()->currentAccessToken()->delete();

        return response()->json(
            new SessionResource($this->issueToken($user, $target, $request))
        );
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(status: 204);
    }

    /** Every device with a live session, so one can be signed out remotely. */
    public function devices(Request $request): JsonResponse
    {
        return response()->json([
            'data' => $request->user()->tokens()
                ->latest('last_used_at')
                ->get()
                ->map(fn ($token) => [
                    'id' => $token->id,
                    'name' => $token->name,
                    'current' => $token->id === $request->user()->currentAccessToken()->id,
                    'last_used_at' => $token->last_used_at?->toIso8601String(),
                    'created_at' => $token->created_at->toIso8601String(),
                ]),
        ]);
    }

    public function revokeDevice(Request $request, int $token): JsonResponse
    {
        $request->user()->tokens()->whereKey($token)->delete();

        return response()->json(status: 204);
    }

    /**
     * @return array{user: User, token: string, profile: string}
     */
    private function issueToken(User $user, string $profile, Request $request): array
    {
        $user->forceFill(['active_profile' => $profile])->save();

        $token = $user->createToken(
            $request->string('device_name')->toString() ?: 'mobile',
            ["profile:{$profile}"],
        );

        return [
            'user' => $user->load(['business', 'interests']),
            'token' => $token->plainTextToken,
            'profile' => $profile,
        ];
    }
}
