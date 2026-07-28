<?php

declare(strict_types=1);

namespace App\Domain\Discovery;

use App\Models\Business;
use App\Models\Connection;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;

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
            ->whereHas('targetInterests', fn (Builder $q) => $q->whereIn('interests.id', $interests));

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
}
