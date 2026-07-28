<?php

declare(strict_types=1);

namespace App\Domain\Sync;

use App\Models\SyncRequest;
use Illuminate\Support\Facades\DB;

/**
 * No.
 *
 * Terminal, and it costs nothing — declining is not a break, so there is no
 * reward to forfeit and no hold to release. Nothing was ever charged, because
 * a request is not a connection.
 */
final class DeclineSync
{
    public function __invoke(SyncRequest $request, string $status = SyncRequest::DECLINED): SyncRequest
    {
        return DB::transaction(function () use ($request, $status) {
            $fresh = SyncRequest::whereKey($request->id)->lockForUpdate()->first();

            if ($fresh === null || ! $fresh->isPending()) {
                throw SyncException::notPending();
            }

            $fresh->forceFill([
                'status' => $status,
                'responded_at' => now(),
            ])->save();

            return $fresh;
        });
    }
}
