<?php

declare(strict_types=1);

namespace App\Domain\Moderation;

use App\Domain\Rewards\BreakConnection;
use App\Domain\Rewards\ConnectionBreak;
use App\Models\Admin;
use App\Models\ConnectionFlag;

/**
 * An administrator decides on a report.
 *
 * Upholding a flag can break the connection, and this is the ONLY path by
 * which a report affects money — a customer or merchant reporting each other
 * changes nothing on its own. Even here, the break is recorded as
 * `verificationFailed` rather than as a customer action, because that is
 * what actually happened: we could not stand behind the connection.
 */
final class ResolveFlag
{
    public function __construct(private readonly BreakConnection $break) {}

    public function uphold(ConnectionFlag $flag, Admin $admin, ?string $note = null): ConnectionFlag
    {
        $flag->forceFill([
            'status' => ConnectionFlag::UPHELD,
            'resolved_at' => now(),
            'resolution_note' => $note,
        ])->save();

        ($this->break)($flag->connection, ConnectionBreak::VerificationFailed);

        activity()
            ->causedBy($admin)
            ->performedOn($flag)
            ->withProperties(['note' => $note])
            ->log('flag.upheld');

        return $flag->fresh();
    }

    public function dismiss(ConnectionFlag $flag, Admin $admin, ?string $note = null): ConnectionFlag
    {
        $flag->forceFill([
            'status' => ConnectionFlag::DISMISSED,
            'resolved_at' => now(),
            'resolution_note' => $note,
        ])->save();

        activity()->causedBy($admin)->performedOn($flag)->log('flag.dismissed');

        return $flag->fresh();
    }
}
