<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

/**
 * Every account the money can sit in.
 *
 * The set is deliberately small and closed. A new kind means a new place money
 * can hide, so adding one should require thinking about what balances it.
 */
enum AccountKind: string
{
    /** A customer's withdrawable earnings. Only a cleared reward credits it. */
    case UserAvailable = 'user_available';

    /** A merchant's spendable wallet, topped up through Paystack. */
    case BusinessAvailable = 'business_available';

    /**
     * Reserved against pending rewards.
     *
     * The merchant cannot spend it and the customer has not earned it. It sits
     * here for the length of the clearance window and then goes one way or the
     * other — to the customer and the platform if the connection held, back to
     * the merchant if it did not.
     */
    case BusinessHeld = 'business_held';

    /** The platform's ₦11 share, recognised only when a reward clears. */
    case PlatformRevenue = 'platform_revenue';

    /**
     * The boundary with the outside world.
     *
     * Money entering from Paystack is debited here and money leaving is
     * credited back, so this account carries the negative of everything the
     * system currently holds. It is what makes the global sum zero, and
     * reconciling it against Paystack's settlement report is how you find out
     * that the two disagree.
     */
    case Settlement = 'settlement';

    /**
     * Whether this account is allowed to go below zero.
     *
     * Only the two boundary accounts are. A customer wallet or a merchant
     * wallet going negative means we have paid out money that was never there,
     * so the attempt is refused rather than recorded.
     */
    public function allowsNegative(): bool
    {
        return match ($this) {
            self::Settlement, self::PlatformRevenue => true,
            default => false,
        };
    }

    /** Platform accounts have no owner — there is one of each, globally. */
    public function isPlatformOwned(): bool
    {
        return match ($this) {
            self::Settlement, self::PlatformRevenue => true,
            default => false,
        };
    }

    public function label(): string
    {
        return match ($this) {
            self::UserAvailable => 'Customer balance',
            self::BusinessAvailable => 'Merchant wallet',
            self::BusinessHeld => 'Held against pending rewards',
            self::PlatformRevenue => 'Platform revenue',
            self::Settlement => 'Settlement (external)',
        };
    }
}
