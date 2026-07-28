<?php

declare(strict_types=1);

namespace App\Domain\Rewards;

/**
 * How a connection ended. Mirrors `ConnectionBreak` on the client.
 */
enum ConnectionBreak: string
{
    /** The customer removed the business from their contacts. */
    case CustomerUnsynced = 'customer_unsynced';

    /** The customer blocked the business. */
    case CustomerBlocked = 'customer_blocked';

    /** The saved contact could not be confirmed as still present. */
    case VerificationFailed = 'verification_failed';

    /** The business dropped the customer. */
    case BusinessRemoved = 'business_removed';

    /**
     * Whether this break costs the customer their pending reward.
     *
     * R2/R3. Everything the customer controls forfeits; a business dropping
     * the customer does not. Without that asymmetry a business could take the
     * connection, drop it inside the window, and keep its money — which would
     * turn the whole mechanic into a way to acquire contacts for free.
     */
    public function forfeitsReward(): bool
    {
        return $this !== self::BusinessRemoved;
    }

    /** Whose action this was, for the audit trail and for support. */
    public function initiatedByCustomer(): bool
    {
        return match ($this) {
            self::CustomerUnsynced, self::CustomerBlocked => true,
            default => false,
        };
    }
}
