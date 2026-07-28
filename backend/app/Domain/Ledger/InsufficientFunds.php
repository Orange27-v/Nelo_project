<?php

declare(strict_types=1);

namespace App\Domain\Ledger;

use App\Models\LedgerAccount;
use App\Support\Money;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * The account does not hold enough to cover the movement.
 *
 * A real, expected outcome rather than a fault: a merchant runs their wallet
 * down, and the answer is to top up. `doc.md:1938` asks for exactly this —
 * "Insufficient funds → show clear top-up CTA".
 */
final class InsufficientFunds extends RuntimeException
{
    private function __construct(
        public readonly Money $available,
        public readonly Money $required,
        public readonly AccountKind $kind,
        string $message,
    ) {
        parent::__construct($message);
    }

    public static function in(LedgerAccount $account, Money $required): self
    {
        return new self(
            available: $account->balance(),
            required: $required,
            kind: $account->kind,
            message: sprintf(
                '%s holds %s, which does not cover %s.',
                $account->kind->label(),
                $account->balance()->format(),
                $required->format(),
            ),
        );
    }

    public function shortfall(): Money
    {
        return $this->required->minus($this->available);
    }

    public function render(Request $request): JsonResponse
    {
        $isMerchant = $this->kind === AccountKind::BusinessAvailable;

        return response()->json([
            'error' => 'insufficient_funds',
            'message' => $isMerchant
                ? 'Your wallet does not cover this. Top up to continue.'
                : 'That is more than your available balance.',
            'available_kobo' => $this->available->kobo,
            'required_kobo' => $this->required->kobo,
            'shortfall_kobo' => $this->shortfall()->kobo,
        ], 422);
    }
}
