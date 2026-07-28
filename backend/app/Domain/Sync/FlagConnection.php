<?php

declare(strict_types=1);

namespace App\Domain\Sync;

use App\Models\Connection;
use App\Models\ConnectionFlag;
use App\Models\User;

/**
 * Report a connection for a human to look at.
 *
 * Flagging on its own changes nothing about the money: it does not break the
 * connection and it does not forfeit the reward. An automatic forfeit on
 * report would make "flag them" a way to claw money back, which R4 forbids
 * once cleared and R6 forbids by surprise before then. An administrator
 * decides, from the review queue.
 */
final class FlagConnection
{
    public function __invoke(
        Connection $connection,
        User $reporter,
        string $side,
        string $reason,
        ?string $detail = null,
    ): ConnectionFlag {
        return ConnectionFlag::updateOrCreate(
            [
                'connection_id' => $connection->id,
                'reported_by' => $reporter->id,
            ],
            [
                'reporter_side' => $side,
                'reason' => $reason,
                'detail' => $detail,
                'status' => ConnectionFlag::OPEN,
            ],
        );
    }
}
