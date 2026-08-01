<?php

declare(strict_types=1);

namespace App\Domain\Discovery;

use App\Domain\Ledger\AccountKind;
use App\Models\Business;
use App\Models\Connection;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Support\Facades\DB;

/**
 * Businesses a customer might want to sync with.
 *
 * The mirror image of the lead search, and the same boundary read the other
 * way: a customer sees businesses in the categories they chose. Nothing else
 * reaches their Discover screen, which is what "you choose who reaches you"
 * means in practice rather than in copy.
 *
 * Verified businesses rank first — verification is a paid signal
 * (doc.md:438) and the thing it buys is visibility.
 */
final class CustomerFeed
{
    /** @param array{state?: string, interests?: array<string>, search?: string} $filters */
    public function __invoke(
        User $user,
        array $filters = [],
        int $perPage = 20,
    ): LengthAwarePaginator {
        $interests = $user->interests()->pluck('interests.id');

        $query = Business::query()
            ->with(['user:id', 'targetInterests:id,name,slug'])
            ->whereNull('suspended_at')
            // Only businesses whose audience includes something this customer
            // chose. An empty interest set means an empty feed, which is
            // correct — nobody has permission to reach them yet.
            ->whereHas('targetInterests', fn (Builder $q) => $q->whereIn('interests.id', $interests))
            ->whereIn('id', $this->solvent());

        if (! empty($filters['state'])) {
            $query->where('state', $filters['state']);
        }

        if (! empty($filters['search'])) {
            $query->where(fn (Builder $q) => $q
                ->where('name', 'like', '%'.$filters['search'].'%')
                ->orWhere('category', 'like', '%'.$filters['search'].'%'));
        }

        if (! empty($filters['interests'])) {
            $query->whereHas('targetInterests',
                fn (Builder $q) => $q->whereIn('interests.slug', $filters['interests']));
        }

        // Already synced businesses belong on the Syncs screen, not here.
        $query->whereNotIn('id', Connection::where('user_id', $user->id)
            ->where('status', Connection::ACTIVE)
            ->select('business_id'));

        return $query
            ->orderByRaw('verified_at IS NULL')
            ->orderByDesc('verified_at')
            ->orderBy('id')
            ->paginate($perPage);
    }

    /**
     * Businesses whose wallet covers the sync they are being offered for.
     *
     * Accepting a sync places a hold for the full price, so a merchant who
     * cannot cover it fails at the last step — after the customer has chosen
     * them and tapped accept. Better never to have offered: an empty wallet is
     * the merchant's problem to fix, not a dead end for the customer.
     *
     * A subquery against the ledger rather than a cached column on `businesses`.
     * `balance_kobo` is already described as a cache of the entries, reconciled
     * nightly and alerted on when it drifts; a second cache of that would be a
     * second thing to drift, and this one would drift silently.
     */
    private function solvent(): QueryBuilder
    {
        return DB::table('ledger_accounts')
            ->select('owner_id')
            ->where('owner_type', (new Business)->getMorphClass())
            ->where('kind', AccountKind::BusinessAvailable->value)
            ->where('balance_kobo', '>=', (int) config('nelo.sync_price_kobo'));
    }
}
