<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api\V1\Admin;

use App\Domain\Ledger\AccountKind;
use App\Domain\Ledger\Wallet;
use App\Domain\Moderation\SuspendAccount;
use App\Domain\Rewards\RewardStatus;
use App\Http\Controllers\Controller;
use App\Models\Admin;
use App\Models\Business;
use App\Models\Connection;
use App\Models\LedgerAccount;
use App\Models\Payout;
use App\Models\Reward;
use App\Models\Story;
use App\Models\User;
use App\Support\PhoneNumber;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Finding people, and stopping them.
 *
 * The admin routes could already act on a `{user}` or a `{business}`, but
 * there was no way to arrive at one — every existing endpoint is a queue, and
 * a queue only shows you what is already wrong. This is the part that answers
 * "a customer emailed about their account, show me the account".
 */
final class AccountController extends Controller
{
    private const PER_PAGE = 30;

    // --- Customers -------------------------------------------------------

    public function users(Request $request): JsonResponse
    {
        $query = User::query()
            ->withExists('business')
            ->latest('created_at');

        $this->applySearch($query, $request, ['name']);

        if ($request->filled('state')) {
            $query->where('state', $request->string('state')->toString());
        }

        $this->applySuspendedFilter($query, $request);

        $page = $query->paginate(self::PER_PAGE)->withQueryString();

        // Balances come from the ledger, in one query rather than one per row.
        $balances = $this->userBalances($page->getCollection()->pluck('id')->all());

        $page->getCollection()->transform(fn (User $user) => [
            'id' => $user->id,
            'name' => $user->name,
            'phone' => $user->phone,
            'state' => $user->state,
            'lga' => $user->lga,
            'available_kobo' => $balances[$user->id] ?? 0,
            // getAttribute, not ->business_exists: the column is added by the
            // query, so it is not a property the model declares.
            'has_business' => (bool) $user->getAttribute('business_exists'),
            'suspended_at' => $user->suspended_at?->toIso8601String(),
            'created_at' => $user->created_at?->toIso8601String(),
        ]);

        return response()->json($page);
    }

    public function user(User $user, Wallet $wallet): JsonResponse
    {
        $user->load(['interests:id,name', 'business:id,user_id,name,verification_tier,suspended_at']);

        $rewards = Reward::where('user_id', $user->id)
            ->selectRaw('status, count(*) as count, sum(amount_kobo) as total_kobo')
            ->groupBy('status')
            ->get()
            ->keyBy('status');

        return response()->json(['data' => [
            'id' => $user->id,
            'name' => $user->name,
            'phone' => $user->phone,
            'gender' => $user->gender,
            'state' => $user->state,
            'lga' => $user->lga,
            'bio' => $user->bio,
            'interests' => $user->interests->pluck('name'),

            // The consent switches, because "why is this customer invisible to
            // businesses?" is a support question with six possible answers and
            // isReachable() is the one that combines them.
            'allow_syncing' => $user->allow_syncing,
            'pause_earnings' => $user->pause_earnings,
            'contact_permission' => $user->contact_permission,
            'phone_verified_at' => $user->phone_verified_at?->toIso8601String(),
            'is_reachable' => $user->isReachable(),

            'suspended_at' => $user->suspended_at?->toIso8601String(),
            'suspension_reason' => $user->suspension_reason,
            'anonymised_at' => $user->anonymised_at?->toIso8601String(),

            'available_kobo' => $wallet->forUser($user)->balance_kobo,

            /*
             * Pending is derived from the rewards, never read off a column —
             * R8. A stored pending balance is a number that can disagree with
             * the rewards it is meant to summarise.
             */
            'pending_kobo' => (int) ($rewards[RewardStatus::Pending->value]->total_kobo ?? 0),
            'rewards' => collect(RewardStatus::cases())->mapWithKeys(fn (RewardStatus $status) => [
                $status->value => [
                    'count' => (int) ($rewards[$status->value]->count ?? 0),
                    'total_kobo' => (int) ($rewards[$status->value]->total_kobo ?? 0),
                ],
            ]),

            'connections' => [
                'active' => Connection::where('user_id', $user->id)->where('status', Connection::ACTIVE)->count(),
                'broken' => Connection::where('user_id', $user->id)->where('status', Connection::BROKEN)->count(),
            ],

            'business' => $user->business ? [
                'id' => $user->business->id,
                'name' => $user->business->name,
                'verification_tier' => $user->business->verification_tier,
                'suspended_at' => $user->business->suspended_at?->toIso8601String(),
            ] : null,

            'payouts' => Payout::where('user_id', $user->id)
                ->latest('requested_at')->limit(10)
                ->get(['id', 'amount_kobo', 'status', 'requested_at', 'failure_reason']),

            'last_active_at' => $user->last_active_at?->toIso8601String(),
            'created_at' => $user->created_at?->toIso8601String(),
        ]]);
    }

    public function suspendUser(Request $request, Admin $admin, User $user, SuspendAccount $suspend): JsonResponse
    {
        $request->validate(['reason' => ['required', 'string', 'max:500']]);

        return response()->json([
            'data' => $suspend->suspendUser($user, $request->string('reason')->toString(), $admin),
        ]);
    }

    public function restoreUser(Admin $admin, User $user, SuspendAccount $suspend): JsonResponse
    {
        return response()->json(['data' => $suspend->restoreUser($user, $admin)]);
    }

    // --- Businesses ------------------------------------------------------

    public function businesses(Request $request): JsonResponse
    {
        $query = Business::query()
            // Named explicitly: addSelect on a query with no select list
            // replaces the implicit `*` with just the subquery.
            ->select('businesses.*')
            // A correlated subquery rather than withCount: Business has no
            // connections relation, and adding one to a shared model to serve
            // a single admin list is more coupling than the list is worth.
            ->addSelect(['active_connections' => Connection::selectRaw('count(*)')
                ->whereColumn('business_id', 'businesses.id')
                ->where('status', Connection::ACTIVE),
            ])
            ->latest('created_at');

        $this->applySearch($query, $request, ['name', 'email']);

        if ($request->filled('tier')) {
            $query->where('verification_tier', $request->string('tier')->toString());
        }

        if ($request->filled('category')) {
            $query->where('category', $request->string('category')->toString());
        }

        $this->applySuspendedFilter($query, $request);

        return response()->json($query->paginate(self::PER_PAGE)->withQueryString());
    }

    public function business(Business $business, Wallet $wallet): JsonResponse
    {
        $business->load(['user:id,name,phone', 'targetInterests:id,name']);

        return response()->json(['data' => [
            'id' => $business->id,
            'name' => $business->name,
            'category' => $business->category,
            'tagline' => $business->tagline,
            'email' => $business->email,
            'phone' => $business->phone,
            'state' => $business->state,
            'lga' => $business->lga,
            'verification_tier' => $business->verification_tier,
            'verified_at' => $business->verified_at?->toIso8601String(),
            'allow_business_sync' => $business->allow_business_sync,
            'target_interests' => $business->targetInterests->pluck('name'),

            'suspended_at' => $business->suspended_at?->toIso8601String(),
            'suspension_reason' => $business->suspension_reason,

            'owner' => [
                'id' => $business->user->id,
                'name' => $business->user->name,
                'phone' => $business->user->phone,
            ],

            'wallet_kobo' => $wallet->forBusiness($business)->balance_kobo,

            // What they cannot spend, because it is reserved against rewards
            // that have not cleared yet.
            'held_kobo' => $wallet->heldFor($business)->balance_kobo,

            'connections' => [
                'active' => Connection::where('business_id', $business->id)->where('status', Connection::ACTIVE)->count(),
                'broken' => Connection::where('business_id', $business->id)->where('status', Connection::BROKEN)->count(),
            ],

            'spent_kobo' => (int) Reward::where('business_id', $business->id)
                ->where('status', RewardStatus::Cleared->value)
                ->sum('sync_price_kobo'),

            'stories' => Story::where('business_id', $business->id)
                ->latest('id')->limit(10)
                ->get(['id', 'kind', 'caption', 'status', 'moderation_status', 'view_count', 'published_at']),

            'created_at' => $business->created_at?->toIso8601String(),
        ]]);
    }

    public function suspendBusiness(Request $request, Admin $admin, Business $business, SuspendAccount $suspend): JsonResponse
    {
        $request->validate(['reason' => ['required', 'string', 'max:500']]);

        return response()->json([
            'data' => $suspend->suspendBusiness($business, $request->string('reason')->toString(), $admin),
        ]);
    }

    public function restoreBusiness(Admin $admin, Business $business, SuspendAccount $suspend): JsonResponse
    {
        return response()->json(['data' => $suspend->restoreBusiness($business, $admin)]);
    }

    // --- Shared ----------------------------------------------------------

    /**
     * Search by name, or by phone however it was typed.
     *
     * Phones are stored E.164 and an administrator reading one off a support
     * ticket will type `0810…`. Normalising the needle rather than the
     * haystack keeps the column indexable; falling back to a LIKE on the raw
     * input means a partial number still finds something.
     *
     * @param  Builder<covariant \Illuminate\Database\Eloquent\Model>  $query
     * @param  list<string>  $columns
     */
    private function applySearch(Builder $query, Request $request, array $columns): void
    {
        if (! $request->filled('q')) {
            return;
        }

        $term = trim($request->string('q')->toString());
        $phone = PhoneNumber::tryParse($term);

        $query->where(function (Builder $inner) use ($columns, $term, $phone): void {
            foreach ($columns as $column) {
                $inner->orWhere($column, 'like', '%'.$term.'%');
            }

            if ($phone) {
                $inner->orWhere('phone', (string) $phone);
            } else {
                $inner->orWhere('phone', 'like', '%'.$term.'%');
            }
        });
    }

    /** @param  Builder<covariant \Illuminate\Database\Eloquent\Model>  $query */
    private function applySuspendedFilter(Builder $query, Request $request): void
    {
        if (! $request->has('suspended')) {
            return;
        }

        $request->boolean('suspended')
            ? $query->whereNotNull('suspended_at')
            : $query->whereNull('suspended_at');
    }

    /**
     * Available balances for a page of customers, in one query.
     *
     * @param  list<int>  $userIds
     * @return array<int, int>
     */
    private function userBalances(array $userIds): array
    {
        if ($userIds === []) {
            return [];
        }

        return LedgerAccount::where('owner_type', User::class)
            ->whereIn('owner_id', $userIds)
            ->where('kind', AccountKind::UserAvailable)
            ->pluck('balance_kobo', 'owner_id')
            ->all();
    }
}
