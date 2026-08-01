<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Domain\Ledger\InsufficientFunds;
use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Ledger\Wallet;
use App\Domain\Identity\RecordConsent;
use App\Domain\Rewards\BreakConnection;
use App\Domain\Rewards\ClearReward;
use App\Domain\Rewards\ConnectionBreak;
use App\Domain\Stories\ChargeQualifiedView;
use App\Domain\Stories\ClearViewReward;
use App\Domain\Stories\FundCampaign;
use App\Domain\Sync\AcceptSync;
use App\Domain\Sync\RequestSync;
use App\Domain\Sync\SyncException;
use App\Models\Business;
use App\Models\Connection;
use App\Models\Interest;
use App\Models\Reward;
use App\Models\Story;
use App\Models\StoryView;
use App\Models\StoryViewReward;
use App\Models\User;
use App\Models\ViewRate;
use App\Support\Money;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

/**
 * A populated marketplace to develop against.
 *
 * Deliberately NOT wired into DatabaseSeeder — that runs on deploy, and this
 * writes a hundred merchants and real money movements. Run it by name:
 *
 *     php artisan db:seed --class=DemoSeeder
 *
 * Everything goes through the domain actions rather than straight into tables.
 * A seeder that wrote ledger rows itself would produce a database that looks
 * right and does not balance, and `ReconcileLedger` would start alerting on
 * drift that was never a bug. It is slower this way and it is the only way the
 * result is worth developing against — the final step asserts the ledger sums
 * to zero.
 *
 * History is made by moving the clock rather than by back-writing timestamps,
 * so a reward that cleared went through the same clearance check a real one
 * does.
 */
class DemoSeeder extends Seeder
{
    private const CUSTOMERS = 20;

    private const BUSINESSES = 100;

    /** How far back the history reaches. */
    private const DAYS = 60;

    /**
     * Names, kept within their own tradition.
     *
     * Pairing across groups produces combinations no Nigerian would read as a
     * real name, which is worse than fewer names — the point of seeding with
     * these is that a screen full of them looks like the market it is for.
     *
     * @var array<string, array{first: array<string>, last: array<string>}>
     */
    private const NAMES = [
        'yoruba' => [
            'first' => ['Adebayo', 'Folake', 'Tunde', 'Bisi', 'Yemi', 'Kemi', 'Segun', 'Bukola',
                'Femi', 'Ronke', 'Wale', 'Titilayo', 'Gbenga', 'Omolara', 'Sola', 'Adunni'],
            'last' => ['Ogunleye', 'Adeyemi', 'Bakare', 'Oluwaseun', 'Alabi', 'Adewale',
                'Afolabi', 'Balogun', 'Oyelaran', 'Ademola', 'Sanusi', 'Ogundipe'],
        ],
        'igbo' => [
            'first' => ['Chidinma', 'Emeka', 'Ngozi', 'Obinna', 'Amaka', 'Ifeanyi', 'Chioma',
                'Nnamdi', 'Adaeze', 'Uchenna', 'Ifeoma', 'Chukwuemeka', 'Nkechi', 'Ekene'],
            'last' => ['Okeke', 'Nwosu', 'Eze', 'Chukwu', 'Obi', 'Okafor', 'Nwachukwu',
                'Anyanwu', 'Iheanacho', 'Onyeka', 'Madueke', 'Okonkwo'],
        ],
        'hausa' => [
            'first' => ['Aisha', 'Musa', 'Fatima', 'Ibrahim', 'Halima', 'Sani', 'Zainab',
                'Abubakar', 'Hauwa', 'Yusuf', 'Maryam', 'Bashir', 'Amina', 'Suleiman'],
            'last' => ['Bello', 'Abubakar', 'Sani', 'Yusuf', 'Danjuma', 'Aliyu', 'Garba',
                'Lawal', 'Usman', 'Shehu', 'Maikudi', 'Tanko'],
        ],
        'south-south' => [
            'first' => ['Blessing', 'Mercy', 'Preye', 'Ebiere', 'Tamuno', 'Itoro', 'Iniobong',
                'Doubra', 'Bariza', 'Eno'],
            'last' => ['Etim', 'Akpan', 'Ekpo', 'Amachree', 'Briggs', 'Wilcox', 'Douglas',
                'Effiong', 'Bassey', 'Oweifa'],
        ],
    ];

    /**
     * Where people are, using real local governments.
     *
     * @var array<string, array<string>>
     */
    private const PLACES = [
        'Lagos' => ['Ikeja', 'Surulere', 'Eti-Osa', 'Alimosho', 'Yaba', 'Oshodi-Isolo', 'Ikorodu'],
        'Kano' => ['Nassarawa', 'Fagge', 'Dala', 'Municipal', 'Tarauni'],
        'Rivers' => ['Port Harcourt', 'Obio-Akpor', 'Eleme'],
        'Enugu' => ['Enugu North', 'Enugu South', 'Nsukka'],
        'Oyo' => ['Ibadan North', 'Ibadan South-West', 'Egbeda'],
        'FCT' => ['Municipal', 'Bwari', 'Gwagwalada'],
        'Anambra' => ['Onitsha North', 'Awka South', 'Nnewi North'],
        'Kaduna' => ['Kaduna North', 'Kaduna South', 'Zaria'],
        'Delta' => ['Warri South', 'Uvwie', 'Oshimili South'],
        'Ogun' => ['Abeokuta South', 'Ado-Odo/Ota', 'Ijebu Ode'],
    ];

    /**
     * The trades, each tied to the interest slugs a customer would have chosen.
     *
     * The slugs are the consent boundary — a business targeting nothing a
     * customer picked is invisible to them — so a demo with mismatched
     * categories produces an empty Discover screen and looks broken.
     *
     * @var array<int, array{label: string, interests: array<string>, names: array<string>}>
     */
    private const TRADES = [
        [
            'label' => 'Fashion & Apparel',
            'interests' => ['ankara-native-wear', 'fashion-apparel', 'aso-ebi-events'],
            'names' => ['Adire House', 'Aso Oke Palace', 'Ankara Republic', 'Lace & Gele',
                'Owambe Collections', 'Agbada Corner', 'Iro & Buba Studio', 'Kampala Threads'],
        ],
        [
            'label' => 'Food & Catering',
            'interests' => ['jollof-local-delicacies', 'restaurant-delivery', 'catering', 'fresh-food'],
            'names' => ['Jollof Republic', 'Mama Put Kitchen', 'Buka Express', 'Egusi Pot',
                'Ofada Bowl', 'Amala Skye', 'Banga Kitchen', 'Nkwobi Lounge'],
        ],
        [
            'label' => 'Suya & Grills',
            'interests' => ['suya-grills', 'restaurant-delivery'],
            'names' => ['Mallam Suya Spot', 'Kilishi Corner', 'Asun Grill House', 'Balango Grills'],
        ],
        [
            'label' => 'Hair & Beauty',
            'interests' => ['hair-braiding-barbing', 'accessories'],
            'names' => ['Braids by Ngozi', 'Kinky Roots Salon', 'Barbing Bros', 'Gele Glam Studio',
                'Shea Butter Beauty', 'Fixings Hair Bar'],
        ],
        [
            'label' => 'Electronics',
            'interests' => ['electronics', 'phones-gadgets', 'laptops-computers'],
            'names' => ['Computer Village Hub', 'Gadget Plug', 'Alaba Electronics',
                'Phone Doctor', 'Tech Bridge', 'Solar Power Depot'],
        ],
        [
            'label' => 'POS & Fintech',
            'interests' => ['pos-business', 'utility-bill-payments'],
            'names' => ['Quick POS Services', 'Cash Point Agent', 'Naira Wallet Agents',
                'Kudi Express'],
        ],
        [
            'label' => 'Logistics',
            'interests' => ['trucking-haulage', 'ride-hailing-uber-bolt'],
            'names' => ['Okada Express', 'Danfo Logistics', 'Swift Dispatch', 'Keke Runners',
                'Trailer Line Haulage'],
        ],
        [
            'label' => 'Groceries & Produce',
            'interests' => ['local-produce', 'fresh-food'],
            'names' => ['Mile 12 Produce', 'Garri & Grains', 'Farm Fresh Naija', 'Yam Barn',
                'Palm Oil Depot'],
        ],
        [
            'label' => 'Real Estate',
            'interests' => ['real-estate', 'apartment-rentals'],
            'names' => ['Lekki Homes', 'Shortlet Naija', 'Landlord Konnect', 'Estate Gate'],
        ],
        [
            'label' => 'Events',
            'interests' => ['aso-ebi-events', 'event-venue-rentals', 'catering'],
            'names' => ['Owambe Planners', 'Canopy & Chairs', 'Wedding Bells NG', 'Party Jollof Co'],
        ],
        [
            'label' => 'Media & Entertainment',
            'interests' => ['afrobeats-vibes', 'nollywood-movies', 'skit-making'],
            'names' => ['Afrobeat Studios', 'Nollywood Reels', 'Skit Factory', 'Alte Sounds'],
        ],
        [
            'label' => 'Professional Services',
            'interests' => ['professional-services', 'accounting-finance', 'legal-services'],
            'names' => ['Ledger & Co Accountants', 'Chambers Legal', 'Naija Tax Desk',
                'Consult Afrik'],
        ],
        [
            'label' => 'Home Services',
            'interests' => ['home-services', 'plumbing', 'cleaning-services', 'electrical-services'],
            'names' => ['Fix-It Plumbers', 'Spotless Cleaners', 'Wired Right Electrics',
                'Handyman Naija'],
        ],
    ];

    /** Words that turn a trade name into a business name, Nigerian style. */
    private const SUFFIXES = [
        'Ventures', 'Enterprises', 'Nigeria Ltd', '& Sons', 'Global Services',
        'Concepts', 'Investments', 'Stores', '', '',
    ];

    public function run(): void
    {
        $rate = $this->rates();

        $this->command->info('Seeding people…');
        $customers = $this->customers();
        $businesses = $this->businesses();

        $this->command->info('Funding merchant wallets…');
        $this->fund($businesses);

        $this->command->info('Building sync history…');
        $this->syncHistory($customers, $businesses);

        $this->command->info('Posting stories and campaigns…');
        $stories = $this->stories($businesses);
        $this->viewHistory($customers, $stories, $rate);

        Carbon::setTestNow();

        $this->report();
    }

    /** Turn the rewarded-view mechanic on, so campaigns have something to pay. */
    private function rates(): ViewRate
    {
        $rate = ViewRate::current();

        return $rate->exists
            ? tap($rate)->update(['is_active' => true])
            : ViewRate::create(['is_active' => true] + ViewRate::DEFAULTS);
    }

    /** @return Collection<int, User> */
    private function customers(): Collection
    {
        $interests = Interest::pluck('id', 'slug');

        return collect(range(1, self::CUSTOMERS))->map(function (int $n) use ($interests) {
            [$state, $lga] = $this->somewhere($n);

            $user = User::factory()->create([
                'name' => $this->personName($n),
                'state' => $state,
                'lga' => $lga,
                // A handful who have opted out, so the screens that respect
                // that have something to respect.
                'allow_syncing' => $n % 17 !== 0,
                'pause_earnings' => $n % 19 === 0,
            ]);

            // Their consent boundary. Without it Discover is empty and every
            // story is invisible, which reads as a broken build rather than a
            // seeded one.
            $chosen = collect(self::TRADES)
                ->shuffle()
                ->take(random_int(3, 6))
                ->flatMap(fn (array $trade) => $trade['interests'])
                ->unique()
                ->map(fn (string $slug) => $interests[$slug] ?? null)
                ->filter()
                ->values();

            $user->interests()->syncWithoutDetaching($chosen);
            $this->consent($user, 'user');

            return $user;
        });
    }

    /**
     * Accept the current handbook on a seeded account's behalf.
     *
     * Without it every seeded login lands on the terms screen instead of the
     * dashboard, because `SessionResource::nextStep` looks for a consent at the
     * *current* legal version and a bump makes every older one stale. That is
     * correct behaviour and exactly wrong for a demo you want to log into.
     *
     * Recorded through RecordConsent so the version comes from config, the same
     * way a real acceptance does.
     */
    private function consent(User $user, string $audience): void
    {
        $record = app(RecordConsent::class);

        foreach (["terms.{$audience}", "privacy.{$audience}"] as $document) {
            $record($user, $document);
        }
    }

    /** @return Collection<int, Business> */
    private function businesses(): Collection
    {
        $interests = Interest::pluck('id', 'slug');
        $used = [];

        return collect(range(1, self::BUSINESSES))->map(function (int $n) use ($interests, &$used) {
            $trade = self::TRADES[$n % count(self::TRADES)];
            [$state, $lga] = $this->somewhere($n * 3);

            $name = $this->businessName($trade, $n, $used);

            $owner = User::factory()->create([
                'name' => $this->personName($n * 7),
                'active_profile' => User::PROFILE_BUSINESS,
                'state' => $state,
                'lga' => $lga,
            ]);

            /*
             * The owner's own interests, which are separate from the ones the
             * business targets. The funnel checks the person's list, so an
             * owner without one is sent to the interests screen on every login
             * however complete the business record is.
             */
            $owner->interests()->syncWithoutDetaching(
                collect($trade['interests'])
                    ->map(fn (string $slug) => $interests[$slug] ?? null)
                    ->filter()
                    ->values()
            );

            /*
             * Both audiences. The funnel checks `terms.user` whichever profile
             * is active — an owner holds a customer account with a business
             * attached, not a separate identity — so recording only the
             * merchant terms leaves them stuck on the terms screen.
             */
            $this->consent($owner, 'user');
            $this->consent($owner, 'business');

            $business = Business::factory()->create([
                'user_id' => $owner->id,
                'name' => $name,
                'category' => $trade['label'],
                'tagline' => $this->tagline($trade),
                'state' => $state,
                'lga' => $lga,
                // A third carry a paid tier, which is what ranks them first in
                // Discover.
                'verification_tier' => match (true) {
                    $n % 11 === 0 => Business::TIER_GOLD,
                    $n % 5 === 0 => Business::TIER_VERIFIED,
                    default => Business::TIER_NONE,
                },
                'verified_at' => $n % 5 === 0 ? now()->subDays($n % 40) : null,
                // Two suspended, so the moderation paths are exercised.
                'suspended_at' => $n % 47 === 0 ? now()->subDays(3) : null,
                'suspension_reason' => $n % 47 === 0 ? 'Reported for misleading pricing' : null,
            ]);

            $business->targetInterests()->syncWithoutDetaching(
                collect($trade['interests'])
                    ->map(fn (string $slug) => $interests[$slug] ?? null)
                    ->filter()
                    ->values()
            );

            return $business;
        });
    }

    /**
     * Put money in merchant wallets.
     *
     * Ten are left empty on purpose. A broke merchant cannot post and is not
     * offered for syncing, and that gate is only worth having if there is
     * something in the data that trips it.
     *
     * @param  Collection<int, Business>  $businesses
     */
    private function fund(Collection $businesses): void
    {
        $post = app(PostTransaction::class);
        $wallet = app(Wallet::class);

        $businesses->each(function (Business $business, int $i) use ($post, $wallet) {
            if ($i % 10 === 9) {
                return; // left with nothing
            }

            $naira = [2_000, 5_000, 12_000, 25_000, 60_000][$i % 5];

            $post(
                type: 'topup',
                legs: [
                    Leg::debit($wallet->settlement(), Money::fromNaira($naira)),
                    Leg::credit($wallet->forBusiness($business), Money::fromNaira($naira)),
                ],
                idempotencyKey: "demo:topup:{$business->id}",
            );
        });
    }

    /**
     * Sixty days of asking, accepting, holding and breaking.
     *
     * @param  Collection<int, User>  $customers
     * @param  Collection<int, Business>  $businesses
     */
    private function syncHistory(Collection $customers, Collection $businesses): void
    {
        $request = app(RequestSync::class);
        $accept = app(AcceptSync::class);
        $clear = app(ClearReward::class);
        $break = app(BreakConnection::class);

        $pairs = 0;

        foreach ($customers as $c => $customer) {
            // Each customer deals with a slice of the market, offset so the
            // slices overlap — a business with several customers is what makes
            // the insights screens worth looking at.
            $slice = $businesses->slice($c * 4, 18)->values();

            foreach ($slice as $b => $business) {
                $daysAgo = self::DAYS - (($pairs * 3) % self::DAYS);
                Carbon::setTestNow(now()->startOfDay()->subDays($daysAgo)->addHours(9 + ($b % 8)));

                try {
                    // Customers ask more often than merchants do.
                    $fromCustomer = ($b % 3) !== 0;

                    $sync = $request(
                        business: $business,
                        user: $customer,
                        initiator: $fromCustomer ? 'customer' : 'business',
                        opensReward: true,
                    );

                    // One in five is left unanswered, which is what the Syncs
                    // screen is mostly showing on any given day.
                    if ($b % 5 === 4) {
                        continue;
                    }

                    $connection = $accept($sync);
                } catch (SyncException|InsufficientFunds) {
                    // Already connected, unreachable, or the merchant cannot
                    // cover the hold. All ordinary.
                    continue;
                } finally {
                    $pairs++;
                }

                // Walk forward past the clearance window and let the real
                // check decide, rather than writing "cleared" into a row.
                Carbon::setTestNow(now()->addDays(config('nelo.clearance_days') + 1));

                if ($b % 7 === 6) {
                    // Broken inside the window: forfeited, not paid.
                    Carbon::setTestNow(now()->subDays(2));
                    $break($connection, ConnectionBreak::CustomerUnsynced);

                    continue;
                }

                $reward = Reward::where('user_id', $customer->id)
                    ->where('business_id', $business->id)
                    ->first();

                if ($reward !== null && $daysAgo > config('nelo.clearance_days')) {
                    $clear($reward);
                }
            }
        }

        Carbon::setTestNow();
    }

    /**
     * Stories, some still running, some long finished, some with a budget.
     *
     * @param  Collection<int, Business>  $businesses
     * @return Collection<int, Story>
     */
    private function stories(Collection $businesses): Collection
    {
        $fund = app(FundCampaign::class);

        return $businesses->flatMap(function (Business $business, int $i) use ($fund) {
            if ($business->isSuspended()) {
                return collect();
            }

            return collect(range(1, ($i % 3) + 1))->map(function (int $n) use ($business, $i, $fund) {
                $live = ($i + $n) % 3 !== 0;
                $isVideo = ($i + $n) % 2 === 0;

                /*
                 * A live story can only be hours old — its window is an hour or
                 * a day — so the campaigns old enough for a view reward to have
                 * cleared are necessarily on stories that have since ended.
                 * That is how it works in production too: the reward outlives
                 * the story it was earned on.
                 */
                Carbon::setTestNow(
                    $live
                        ? now()->subHours($n * 2)
                        : now()->subDays(6 + (($i + $n) % 20))
                );

                $factory = $live
                    ? Story::factory()->live(($i % 4 === 0) ? 'pro' : 'free')
                    : Story::factory()->expired();

                $story = $factory
                    ->create([
                        'business_id' => $business->id,
                        'kind' => $isVideo ? Story::VIDEO : Story::IMAGE,
                        'moderation_status' => Story::MODERATION_APPROVED,
                        'caption' => $this->caption($business),
                        // Real running times: a short clip, a long-form piece,
                        // and the ninety-minute ceiling.
                        'duration_seconds' => $isVideo
                            ? [45, 300, 1_800, 5_400][($i + $n) % 4]
                            : 6,
                    ]);

                /*
                 * Funded while the clock is still back at the story's own
                 * moment. Funding at real "now" would start the campaign after
                 * every view of it, and a campaign that has not started pays
                 * nobody — which is exactly right, and would leave the demo
                 * with no view rewards at all.
                 */
                if ($i % 5 < 2) {
                    try {
                        $fund($story, Money::fromNaira([150, 300, 750][$i % 3]));
                    } catch (InsufficientFunds) {
                        // The merchant spent it on syncs. Fine.
                    }
                }

                Carbon::setTestNow();

                return $story;
            });
        });
    }

    /**
     * People watching, and being paid when they watched enough.
     *
     * @param  Collection<int, User>  $customers
     * @param  Collection<int, Story>  $stories
     */
    private function viewHistory(Collection $customers, Collection $stories, ViewRate $rate): void
    {
        $charge = app(ChargeQualifiedView::class);
        $clear = app(ClearViewReward::class);

        // Re-queried rather than filtered in memory: the stories arrive as a
        // plain collection from flatMap, and the app runs with lazy loading
        // disabled, so the relation has to be eager loaded here.
        $payable = Story::with('campaign')
            ->whereIn('id', $stories->pluck('id'))
            ->whereHas('campaign')
            ->orderBy('id')
            ->get();

        if ($payable->isEmpty()) {
            return;
        }

        // Captured before the clock starts moving, so "how long ago was this"
        // is measured against the real present rather than a fake one.
        $realNow = Carbon::now();

        foreach ($customers as $c => $customer) {
            foreach ($payable->slice($c * 2, 12) as $s => $story) {
                /*
                 * Anchored to when the campaign actually started. A view before
                 * that pays nothing — correctly — so choosing the moment from
                 * anything else is how a demo ends up with no rewards in it.
                 */
                $watchedAt = $story->campaign->starts_at->copy()->addMinutes(30 + $s);

                if ($watchedAt->gt($realNow)) {
                    continue;
                }

                $daysAgo = (int) $watchedAt->diffInDays($realNow);

                Carbon::setTestNow($watchedAt);

                $needed = $rate->qualifyingSeconds($story->duration_seconds);

                // Three in four watch far enough to earn; the rest look and
                // move on, which is what most views are.
                $qualified = ($s % 4) !== 3;

                $view = StoryView::create([
                    'story_id' => $story->id,
                    'user_id' => $customer->id,
                    'viewed_at' => now(),
                    'watched_seconds' => $qualified ? $needed : max(1, intdiv($needed, 3)),
                    'qualified_at' => $qualified ? now()->addSeconds($needed) : null,
                ]);

                $story->increment('view_count');

                if (! $qualified) {
                    Carbon::setTestNow();

                    continue;
                }

                $reward = $charge($view);

                // Old enough to have cleared, so wallets show both a settled
                // balance and something still pending.
                if ($reward !== null && $daysAgo > $rate->clearance_days) {
                    Carbon::setTestNow($realNow);
                    $clear($reward);
                }

                Carbon::setTestNow();
            }
        }

        Carbon::setTestNow();
    }

    /** Say what was built, and prove the money adds up. */
    private function report(): void
    {
        $report = app(ReconcileLedger::class)();

        $this->command->table(
            ['What', 'Count'],
            [
                ['Customers', User::where('active_profile', User::PROFILE_CUSTOMER)->count()],
                ['Businesses', Business::count()],
                ['Connections', Connection::count()],
                ['Sync rewards (cleared)', Reward::where('status', 'cleared')->count()],
                ['Sync rewards (pending)', Reward::where('status', 'pending')->count()],
                ['Sync rewards (forfeited)', Reward::where('status', 'forfeited')->count()],
                ['Stories', Story::count()],
                ['Funded campaigns', \App\Models\StoryCampaign::count()],
                ['Story views', StoryView::count()],
                ['View rewards (cleared)', StoryViewReward::where('status', 'cleared')->count()],
                ['View rewards (pending)', StoryViewReward::where('status', 'pending')->count()],
                ['Ledger balanced', $report->isSound() ? 'yes' : 'NO — DRIFT'],
            ],
        );

        if (! $report->isSound()) {
            $this->command->error(
                'The ledger does not sum to zero. Seeded money was created or destroyed.'
            );
        }
    }

    /** @param array<string, mixed> $trade */
    private function businessName(array $trade, int $n, array &$used): string
    {
        $base = $trade['names'][$n % count($trade['names'])];
        $suffix = self::SUFFIXES[$n % count(self::SUFFIXES)];

        $name = trim("{$base} {$suffix}");

        // Names repeat once the pools wrap; a city keeps them apart the way
        // real branches are kept apart.
        if (isset($used[$name])) {
            $name .= ', '.array_keys(self::PLACES)[$n % count(self::PLACES)];
        }

        $used[$name] = true;

        return $name;
    }

    private function personName(int $n): string
    {
        $groups = array_keys(self::NAMES);
        $group = self::NAMES[$groups[$n % count($groups)]];

        $first = $group['first'][($n * 3) % count($group['first'])];
        $last = $group['last'][($n * 5) % count($group['last'])];

        return "{$first} {$last}";
    }

    /** @return array{0: string, 1: string} */
    private function somewhere(int $n): array
    {
        $states = array_keys(self::PLACES);
        $state = $states[$n % count($states)];
        $lgas = self::PLACES[$state];

        return [$state, $lgas[$n % count($lgas)]];
    }

    /** @param array<string, mixed> $trade */
    private function tagline(array $trade): string
    {
        return match ($trade['label']) {
            'Fashion & Apparel' => 'Ankara, lace and aso-oke, sewn to fit',
            'Food & Catering' => 'Hot jollof and swallow, delivered same day',
            'Suya & Grills' => 'Suya, kilishi and asun, off the grill',
            'Hair & Beauty' => 'Braids, fixings and barbing, walk-ins welcome',
            'Electronics' => 'Phones, laptops and inverters, with warranty',
            'POS & Fintech' => 'Cash-out, transfers and bill payments',
            'Logistics' => 'Same-day dispatch across the state',
            'Groceries & Produce' => 'Foodstuff straight from the farm',
            'Real Estate' => 'Shortlets and yearly rentals, verified',
            'Events' => 'Owambe planning, canopies and catering',
            'Media & Entertainment' => 'Afrobeats, skits and Nollywood content',
            'Professional Services' => 'Accounts, tax and legal, done properly',
            default => 'Plumbing, cleaning and repairs, on call',
        };
    }

    private function caption(Business $business): string
    {
        return collect([
            'New stock just landed — come and see',
            'Weekend promo: buy two, get one',
            'Now delivering to your area',
            'Owambe season is here',
            'Ask for our wholesale price',
            'Open till 8pm all week',
        ])->random()." · {$business->category}";
    }
}
