<?php

declare(strict_types=1);

namespace App\Http\Resources;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * What the app needs to decide which screen to show next.
 *
 * `next_step` exists so the funnel is driven by the server rather than
 * reconstructed in the client: an account that abandoned signup at interests
 * resumes at interests on a new device, and `UserAuthStage` becomes a
 * rendering concern rather than the source of truth.
 */
final class SessionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        /** @var User $user */
        $user = $this->resource['user'];

        return [
            'token' => $this->resource['token'],
            'profile' => $this->resource['profile'],
            'next_step' => $this->nextStep($user),

            /*
             * The version of the terms currently in force.
             *
             * The app bundles the legal text and the server stamps the version
             * on acceptance, so the two can drift: a server on 1.2 and an app
             * still shipping 1.1 would record somebody accepting text they
             * never saw. The app compares this against what it bundled and
             * refuses to collect consent when it is behind.
             */
            'legal_version' => (string) config('nelo.legal_version'),
            'user' => [
                'id' => $user->id,
                'phone' => $user->phone,
                'name' => $user->name,
                'gender' => $user->gender,
                'dob' => $user->dob?->toDateString(),
                'bio' => $user->bio,
                'state' => $user->state,
                'lga' => $user->lga,
                'interests' => $user->interests->pluck('name'),
                'allow_syncing' => $user->allow_syncing,
                'pause_earnings' => $user->pause_earnings,
                'contact_permission' => $user->contact_permission,
                'notification_permission' => $user->notification_permission,
                'has_business_profile' => $user->relationLoaded('business')
                    ? $user->business !== null
                    : $user->hasBusinessProfile(),
            ],
            'business' => $this->when(
                $user->relationLoaded('business') && $user->business !== null,
                fn () => [
                    'id' => $user->business->id,
                    'name' => $user->business->name,
                    'category' => $user->business->category,
                    'tagline' => $user->business->tagline,
                    'state' => $user->business->state,
                    'lga' => $user->business->lga,
                    'verification_tier' => $user->business->verification_tier,
                    'is_verified' => $user->business->isVerified(),
                ],
            ),
        ];
    }

    /**
     * The first thing still missing, in funnel order. Mirrors the stages in
     * `user_auth_state.dart` without the client having to hold them.
     */
    private function nextStep(User $user): string
    {
        return match (true) {
            $user->state === null || $user->lga === null => 'location',
            $user->interests->isEmpty() => 'interests',
            $user->name === null => 'profile',
            ! $this->hasCurrentConsent($user) => 'terms',
            ! $user->contact_permission => 'contact_permission',
            default => 'done',
        };
    }

    private function hasCurrentConsent(User $user): bool
    {
        return $user->consents()
            ->where('document_id', 'terms.user')
            ->where('version', config('nelo.legal_version', '1.1'))
            ->whereNull('withdrawn_at')
            ->exists();
    }
}
