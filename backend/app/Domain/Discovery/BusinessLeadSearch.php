<?php

declare(strict_types=1);

namespace App\Domain\Discovery;

use App\Models\Business;
use App\Models\Connection;
use App\Models\SyncRequest;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;

/**
 * Customers a business may ask to sync with.
 *
 * The result set carries a name, a city, some interests and a last-active
 * date. It does **not** carry a phone number, and it must never learn how to:
 * a business paying to reach people is not a business being handed a contact
 * list. The number is released at acceptance and nowhere else — see
 * DiscloseContact.
 *
 * Two things are being enforced at once here, and only one of them is a
 * filter. Location and activity are search. The interest join is the consent
 * boundary — a customer who did not choose this category is not merely ranked
 * lower, they are not in the result set at all.
 */
final class BusinessLeadSearch
{
    /**
     * @param  array{state?: string, lga?: string, interests?: array<string>,
     *               active_within_days?: int, search?: string}  $filters
     */
    public function __invoke(
        Business $business,
        array $filters = [],
        int $perPage = 20,
    ): LengthAwarePaginator {
        $query = User::query()
            // The columns a merchant may see. Selecting explicitly rather
            // than excluding means a column added to `users` later cannot
            // leak by default — and `phone` is not on this list.
            ->select(['id', 'name', 'state', 'lga', 'last_active_at', 'created_at'])
            ->with(['interests:id,name,slug'])
            ->whereNotNull('phone_verified_at')
            ->whereNull('anonymised_at')
            ->whereNull('suspended_at')
            // The customer's own switches, from Settings. All three are
            // consent, not preference.
            ->where('allow_syncing', true)
            ->where('pause_earnings', false)
            // Without the contacts permission the device cannot complete a
            // sync, so a merchant would be paying to reach someone who
            // physically cannot accept.
            ->where('contact_permission', true);

        $this->withinChosenCategories($query, $business, $filters['interests'] ?? null);
        $this->excludeAlreadyReached($query, $business);

        if (! empty($filters['state'])) {
            $query->where('state', $filters['state']);
        }

        if (! empty($filters['lga'])) {
            $query->where('lga', $filters['lga']);
        }

        if (! empty($filters['active_within_days'])) {
            $query->where('last_active_at', '>=', now()->subDays((int) $filters['active_within_days']));
        }

        if (! empty($filters['search'])) {
            $query->where('name', 'like', '%'.$filters['search'].'%');
        }

        return $query->orderByDesc('last_active_at')
            ->orderBy('id')
            ->paginate($perPage);
    }

    /**
     * The consent boundary.
     *
     * A customer is reachable only through a category they chose *and* the
     * business targets. Narrowing by `$only` filters within that intersection;
     * it can never widen it, which is why the business's own audience is
     * applied first and the filter is applied to the result.
     */
    private function withinChosenCategories(Builder $query, Business $business, ?array $only): void
    {
        $audience = $business->targetInterests()->pluck('interests.id');

        if ($only !== null && $only !== []) {
            $requested = $business->targetInterests()
                ->whereIn('interests.slug', $only)
                ->pluck('interests.id');

            $audience = $audience->intersect($requested);
        }

        $query->whereHas('interests', fn (Builder $q) => $q->whereIn('interests.id', $audience));
    }

    /** Already connected, or already asked and waiting for an answer. */
    private function excludeAlreadyReached(Builder $query, Business $business): void
    {
        $query
            ->whereNotIn('id', Connection::where('business_id', $business->id)->select('user_id'))
            ->whereNotIn('id', SyncRequest::where('business_id', $business->id)
                ->pending()
                ->select('user_id'));
    }
}
