<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Customer;

use App\Domain\Rewards\RewardStatus;
use App\Http\Controllers\Controller;
use App\Models\Connection;
use App\Models\Consent;
use App\Models\ContactDisclosure;
use App\Models\Reward;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * The customer's own profile screen.
 *
 * Two things live here that are not on the session payload. The first is the
 * activity row — total syncs, total earned, still clearing — which is money
 * arithmetic and therefore the server's to do. The second is the consent
 * record and the disclosure count, which is the honest answer to "who has my
 * number?" and which NDPA gives a person the right to ask.
 */
final class ProfileController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $user = $request->user();

        $consent = Consent::where('user_id', $user->id)
            ->where('audience', 'customer')
            ->whereNull('withdrawn_at')
            ->latest('accepted_at')
            ->first();

        return response()->json([
            'activity' => [
                'total_syncs' => Connection::where('user_id', $user->id)->count(),
                'active_syncs' => Connection::where('user_id', $user->id)
                    ->where('status', Connection::ACTIVE)
                    ->count(),
                // Cleared only. Pending money is not earned yet — it is money
                // that will be theirs if the connection holds, and adding it
                // to a lifetime total would be counting it twice when it does.
                'total_earned_kobo' => (int) Reward::where('user_id', $user->id)
                    ->where('status', RewardStatus::Cleared)
                    ->sum('amount_kobo'),
                'pending_syncs' => Reward::where('user_id', $user->id)
                    ->where('status', RewardStatus::Pending)
                    ->count(),
                'pending_kobo' => (int) Reward::where('user_id', $user->id)
                    ->where('status', RewardStatus::Pending)
                    ->sum('amount_kobo'),
            ],

            'consent' => $consent === null ? null : [
                'document_id' => $consent->document_id,
                'version' => $consent->version,
                'accepted_at' => $consent->accepted_at->toIso8601String(),
                // Whether the terms have moved since. The app re-prompts on
                // this rather than on a constant it shipped, so a new version
                // takes effect without a release.
                'is_current' => $consent->version === (string) config('nelo.legal_version'),
            ],

            // "Who has my number?" — how many times THIS person's number has
            // been released, which is the `subject` side of the disclosure and
            // not the `recipient` side. Every one was a sync they accepted,
            // and NDPA gives them the right to ask for the tally.
            'disclosures' => ContactDisclosure::where('subject_type', $user->getMorphClass())
                ->where('subject_id', $user->id)
                ->count(),
        ]);
    }
}
