<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\Business;
use App\Models\LedgerAccount;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;

/**
 * Finds or opens ledger accounts.
 *
 * Accounts are created on first use rather than at signup: an account with no
 * entries is indistinguishable from one that never existed, and creating them
 * eagerly means every new user writes rows nobody reads.
 */
final class Wallet
{
    /** A customer's withdrawable balance. */
    public function forUser(User $user): LedgerAccount
    {
        return $this->account(AccountKind::UserAvailable, $user);
    }

    /** A merchant's spendable wallet. */
    public function forBusiness(Business $business): LedgerAccount
    {
        return $this->account(AccountKind::BusinessAvailable, $business);
    }

    /** Where a merchant's money sits while a reward is pending. */
    public function heldFor(Business $business): LedgerAccount
    {
        return $this->account(AccountKind::BusinessHeld, $business);
    }

    public function platformRevenue(): LedgerAccount
    {
        return $this->account(AccountKind::PlatformRevenue);
    }

    /** The boundary with Paystack and the world outside. */
    public function settlement(): LedgerAccount
    {
        return $this->account(AccountKind::Settlement);
    }

    private function account(AccountKind $kind, ?Model $owner = null): LedgerAccount
    {
        // The unique index on (owner_type, owner_id, kind) is what makes this
        // safe when two requests open the same account at once — the loser of
        // the race reads the winner's row rather than creating a second.
        return LedgerAccount::firstOrCreate(
            [
                'owner_type' => $owner?->getMorphClass(),
                'owner_id' => $owner?->getKey(),
                'kind' => $kind,
            ],
            ['balance_kobo' => 0],
        );
    }
}
