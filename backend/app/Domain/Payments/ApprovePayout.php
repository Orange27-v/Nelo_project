<?php

declare(strict_types=1);

namespace App\Domain\Payments;

use App\Jobs\SendPayoutTransfer;
use App\Models\Admin;
use App\Models\Payout;
use Illuminate\Support\Facades\DB;

/**
 * A human releases a large withdrawal.
 *
 * The money was already debited when the customer asked, so approving does not
 * move anything — it only lets the transfer leave. Rejecting is what moves
 * money, and that path goes through RefundFailedPayout so the return is a
 * compensating entry rather than an erased one.
 */
final class ApprovePayout
{
    public function __construct(private readonly RefundFailedPayout $refund) {}

    public function approve(Payout $payout, Admin $admin): bool
    {
        // Support staff can read the queue; releasing money needs finance.
        abort_unless($admin->canReleaseMoney(), 403, 'You cannot release payouts.');

        $released = DB::transaction(function () use ($payout, $admin) {
            $fresh = Payout::whereKey($payout->id)->lockForUpdate()->first();

            if ($fresh === null || $fresh->status !== Payout::PENDING_APPROVAL) {
                return null;
            }

            $fresh->forceFill([
                'status' => Payout::QUEUED,
                'approved_at' => now(),
                'approved_by' => $admin->id,
            ])->save();

            return $fresh;
        });

        if ($released === null) {
            return false;
        }

        SendPayoutTransfer::dispatch($released->id);

        return true;
    }

    public function reject(Payout $payout, Admin $admin, string $reason): bool
    {
        abort_unless($admin->canReleaseMoney(), 403, 'You cannot release payouts.');

        // The customer's money comes back. They asked for it and we said no,
        // so leaving them short would be theft by process.
        return ($this->refund)($payout, Payout::FAILED, $reason);
    }
}
