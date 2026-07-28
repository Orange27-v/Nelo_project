<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Domain\Compliance\AnonymiseAccount;
use App\Domain\Compliance\ExportUserData;
use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Moderation\ModerateStory;
use App\Domain\Moderation\ResolveFlag;
use App\Domain\Moderation\SetVerificationTier;
use App\Domain\Payments\ApprovePayout;
use App\Http\Controllers\Controller;
use App\Models\Admin;
use App\Models\Business;
use App\Models\ConnectionFlag;
use App\Models\DataRequest;
use App\Models\Payout;
use App\Models\Story;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * The back office.
 *
 * These are the workflows doc.md asks for — a review queue, payout approval,
 * disputes, reconciliation, verification tiers, and NDPA requests. They are an
 * API rather than a UI so the interface can be swapped without the rules
 * moving; the rules live in the actions this delegates to.
 *
 * Nothing here writes to the ledger directly. Corrections are compensating
 * transactions through the same actions the app uses, which is what
 * append-only means when an administrator is involved.
 */
final class AdminController extends Controller
{
    // --- Review queue --------------------------------------------------

    public function flags(Request $request): JsonResponse
    {
        return response()->json(
            ConnectionFlag::where('status', ConnectionFlag::OPEN)
                ->with(['connection.business:id,name', 'connection.user:id,name', 'reporter:id,name'])
                ->latest('created_at')
                ->paginate(30)
        );
    }

    public function upholdFlag(Request $request, Admin $admin, ConnectionFlag $flag, ResolveFlag $resolve): JsonResponse
    {
        return response()->json(
            $resolve->uphold($flag, $admin, $request->string('note')->toString() ?: null)
        );
    }

    public function dismissFlag(Request $request, Admin $admin, ConnectionFlag $flag, ResolveFlag $resolve): JsonResponse
    {
        return response()->json(
            $resolve->dismiss($flag, $admin, $request->string('note')->toString() ?: null)
        );
    }

    // --- Story moderation ----------------------------------------------

    public function pendingStories(): JsonResponse
    {
        return response()->json(
            Story::where('moderation_status', Story::MODERATION_PENDING)
                ->where('status', Story::READY)
                ->with('business:id,name')
                ->oldest('id')
                ->paginate(30)
        );
    }

    public function approveStory(Admin $admin, Story $story, ModerateStory $moderate): JsonResponse
    {
        return response()->json($moderate->approve($story, $admin));
    }

    public function rejectStory(Request $request, Admin $admin, Story $story, ModerateStory $moderate): JsonResponse
    {
        $request->validate(['note' => ['required', 'string', 'max:500']]);

        return response()->json(
            $moderate->reject($story, $admin, $request->string('note')->toString())
        );
    }

    // --- Payout approval -----------------------------------------------

    public function payouts(): JsonResponse
    {
        return response()->json(
            Payout::where('status', Payout::PENDING_APPROVAL)
                ->with(['user:id,name,phone', 'bankAccount'])
                ->oldest('requested_at')
                ->paginate(30)
        );
    }

    public function approvePayout(Admin $admin, Payout $payout, ApprovePayout $approve): JsonResponse
    {
        return response()->json(['released' => $approve->approve($payout, $admin)]);
    }

    public function rejectPayout(Request $request, Admin $admin, Payout $payout, ApprovePayout $approve): JsonResponse
    {
        $request->validate(['reason' => ['required', 'string', 'max:200']]);

        return response()->json([
            'refunded' => $approve->reject(
                $payout,
                $admin,
                $request->string('reason')->toString(),
            ),
        ]);
    }

    // --- Verification ---------------------------------------------------

    public function setVerification(
        Request $request,
        Admin $admin,
        Business $business,
        SetVerificationTier $setTier,
    ): JsonResponse {
        $request->validate([
            'tier' => ['required', Rule::in([
                Business::TIER_NONE, Business::TIER_VERIFIED,
                Business::TIER_GOLD, Business::TIER_PRO, Business::TIER_ENTERPRISE,
            ])],
        ]);

        return response()->json(
            $setTier($business, $request->string('tier')->toString(), $admin)
        );
    }

    // --- Reconciliation -------------------------------------------------

    /**
     * The books, checked against themselves.
     *
     * Answers 409 when they do not balance, so a monitor can watch this URL
     * and a drift becomes an alert rather than something noticed weeks later.
     */
    public function reconcile(ReconcileLedger $reconcile): JsonResponse
    {
        $report = $reconcile();

        return response()->json([
            'sound' => $report->isSound(),
            'summary' => $report->summary(),
            'accounts_checked' => $report->accountsChecked,
            'total_kobo' => $report->total->kobo,
            'drifted' => $report->drifted,
        ], $report->isSound() ? 200 : 409);
    }

    // --- NDPA -----------------------------------------------------------

    public function dataRequests(): JsonResponse
    {
        return response()->json(
            DataRequest::where('status', DataRequest::PENDING)
                ->with('user:id,name,phone')
                ->oldest('requested_at')
                ->paginate(30)
        );
    }

    public function exportUser(User $user, ExportUserData $export): JsonResponse
    {
        return response()->json($export($user));
    }

    /**
     * Erasure. Anonymises rather than deletes — see AnonymiseAccount for why
     * that is the only honest way to honour it alongside financial retention.
     */
    public function eraseUser(Admin $admin, User $user, AnonymiseAccount $anonymise): JsonResponse
    {
        abort_unless($admin->isOwner(), 403, 'Only an owner may erase an account.');

        $anonymise($user);

        activity()->causedBy($admin)->performedOn($user)->log('user.anonymised');

        return response()->json(['anonymised' => true]);
    }
}
