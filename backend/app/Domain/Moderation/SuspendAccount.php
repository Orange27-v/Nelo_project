<?php

declare(strict_types=1);

namespace App\Domain\Moderation;

use App\Models\Admin;
use App\Models\Business;
use App\Models\User;

/**
 * Blocking access, and only access.
 *
 * The columns this writes have existed since the first migration and are read
 * in five places — EnsureActiveProfile, User::isReachable(), CustomerFeed,
 * BusinessLeadSearch and the story feed — but nothing has ever written them.
 * The enforcement was built and the lever was not.
 *
 * What suspension does NOT do is touch money. A suspended customer's pending
 * rewards go on clearing, and their available balance stays theirs. R4 says
 * cleared money is never clawed back, and the ledger is append-only, so there
 * is no version of "suspend and take the money back" that is honest. If a
 * connection was fraudulent, the instrument for that is a flag upheld through
 * ResolveFlag, which forfeits the specific reward and says why. Suspension is
 * the blunt tool: it stops someone using the platform, and stops there.
 */
final class SuspendAccount
{
    /**
     * A reason is required, not optional.
     *
     * The one thing every suspension gets asked later is "why", usually by
     * someone who was not in the room. A nullable column here would be a
     * column that is null exactly when it matters.
     */
    public function suspendUser(User $user, string $reason, Admin $admin): User
    {
        $user->forceFill([
            'suspended_at' => now(),
            'suspension_reason' => $reason,
        ])->save();

        /*
         * Revoke their sessions.
         *
         * EnsureActiveProfile refuses a suspended account on the next request
         * anyway, so this is not what makes the suspension bite — it is what
         * stops the app sitting on a token that looks live and failing in
         * confusing ways. They are signed out, which is the honest state.
         */
        $user->tokens()->delete();

        activity()->causedBy($admin)->performedOn($user)
            ->withProperties(['reason' => $reason])->log('user.suspended');

        return $user->fresh();
    }

    public function restoreUser(User $user, Admin $admin): User
    {
        $user->forceFill([
            'suspended_at' => null,
            'suspension_reason' => null,
        ])->save();

        activity()->causedBy($admin)->performedOn($user)->log('user.restored');

        return $user->fresh();
    }

    public function suspendBusiness(Business $business, string $reason, Admin $admin): Business
    {
        $business->forceFill([
            'suspended_at' => now(),
            'suspension_reason' => $reason,
        ])->save();

        /*
         * The business profile lives on a user account, and the token carries
         * the profile as an ability. Revoking only the business-profile tokens
         * suspends the merchant without signing the person out of their
         * customer side, which is the correct blast radius: one of the two
         * profiles broke the rules.
         */
        $business->user->tokens()
            ->where('abilities', 'like', '%profile:business%')
            ->delete();

        activity()->causedBy($admin)->performedOn($business)
            ->withProperties(['reason' => $reason])->log('business.suspended');

        return $business->fresh();
    }

    public function restoreBusiness(Business $business, Admin $admin): Business
    {
        $business->forceFill([
            'suspended_at' => null,
            'suspension_reason' => null,
        ])->save();

        activity()->causedBy($admin)->performedOn($business)->log('business.restored');

        return $business->fresh();
    }
}
