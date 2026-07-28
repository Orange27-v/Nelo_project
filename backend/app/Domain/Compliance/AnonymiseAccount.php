<?php

declare(strict_types=1);

namespace App\Domain\Compliance;

use App\Domain\Ledger\Wallet;
use App\Models\Payout;
use App\Models\User;
use Illuminate\Support\Facades\DB;

/**
 * Erasure, done the only way it can honestly be done.
 *
 * **Anonymise, do not delete.** The two rights in tension here are the data
 * subject's right to erasure and the obligation to retain financial records —
 * and a ledger with holes in it is not a ledger. So the personal data is
 * destroyed and the financial skeleton stays, attached to an account that no
 * longer identifies anybody.
 *
 * What goes: phone, name, date of birth, bio, location, bank accounts, chosen
 * interests, live sessions.
 *
 * What stays: ledger entries, rewards, payouts, connections and consent
 * records — the last of these because "we had consent" is a claim you must be
 * able to evidence after the person has gone, and deleting the evidence to
 * honour an erasure request would leave you unable to defend the processing
 * that happened while they were here.
 *
 * `contact_disclosures` also stay. A business that received a number needs to
 * know it was withdrawn, and the regulator's question — who did you give this
 * to — must still have an answer.
 */
final class AnonymiseAccount
{
    public function __construct(private readonly Wallet $wallet) {}

    /** @throws ErasureRefused when money is still moving */
    public function __invoke(User $user): User
    {
        $this->assertSettled($user);

        return DB::transaction(function () use ($user) {
            // The phone is the login and is uniquely indexed, so it cannot
            // simply be nulled — it is replaced with a value that can never
            // collide and can never be dialled.
            $tombstone = sprintf('+000000%09d', $user->id);

            $user->forceFill([
                'phone' => $tombstone,
                'phone_verified_at' => null,
                'name' => null,
                'gender' => null,
                'dob' => null,
                'bio' => null,
                'avatar_path' => null,
                'state' => null,
                'lga' => null,
                'allow_syncing' => false,
                'pause_earnings' => true,
                'contact_permission' => false,
                'notification_permission' => false,
                'anonymised_at' => now(),
            ])->save();

            // Payout destinations are the most sensitive thing held, and
            // nothing needs them once no further payout can be made.
            $user->bankAccounts()->delete();

            // The consent boundary itself: with no interests, no business can
            // reach them even if some other check were missed.
            $user->interests()->detach();

            // Every device signed out. An erased account with a live token is
            // not erased.
            $user->tokens()->delete();

            return $user;
        });
    }

    /**
     * Refuse while money is in flight.
     *
     * Anonymising someone with a pending withdrawal would leave a transfer
     * heading to a bank account we are about to delete, and nobody to tell
     * when it fails.
     */
    private function assertSettled(User $user): void
    {
        if (Payout::where('user_id', $user->id)
            ->whereIn('status', [Payout::PENDING_APPROVAL, Payout::QUEUED, Payout::PROCESSING])
            ->exists()
        ) {
            throw ErasureRefused::payoutInFlight();
        }

        $balance = $this->wallet->forUser($user)->balance();

        // Erasing an account holding money would strand it: the ledger keeps
        // a balance nobody can ever claim.
        if ($balance->isPositive()) {
            throw ErasureRefused::balanceRemaining($balance);
        }
    }
}
