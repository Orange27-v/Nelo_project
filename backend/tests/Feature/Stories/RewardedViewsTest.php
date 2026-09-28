<?php

declare(strict_types=1);

use App\Domain\Ledger\AccountKind;
use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\RewardStatus;
use App\Domain\Stories\ChargeQualifiedView;
use App\Domain\Stories\ClearViewReward;
use App\Domain\Stories\FundCampaign;
use App\Domain\Stories\SettleFinishedCampaigns;
use App\Domain\Stories\SweepMaturedViewRewards;
use App\Jobs\ClearMaturedViewReward;
use App\Models\Business;
use App\Models\Interest;
use App\Models\Story;
use App\Models\StoryCampaign;
use App\Models\StoryView;
use App\Models\StoryViewReward;
use App\Models\User;
use App\Models\ViewRate;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;

/**
 * Paying for attention.
 *
 * The rules under test are the ones that cost real money if they are wrong: a
 * budget that can be overspent, a view that can be paid for twice, a campaign
 * that never gives back what it did not use. The ledger assertions matter more
 * than the HTTP ones — the endpoints are how it is reached, the ledger is
 * whether it is right.
 */
beforeEach(function () {
    $this->wallet = app(Wallet::class);

    $this->interest = Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion']);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchantUser->id]);
    $this->business->targetInterests()->attach($this->interest);

    $this->customer = User::factory()->create();
    $this->customer->interests()->attach($this->interest);

    $this->rate = ViewRate::create(['is_active' => true] + ViewRate::DEFAULTS);

    $this->fund = function (Business $business, int $naira = 10_000) {
        app(PostTransaction::class)(
            type: 'topup',
            legs: [
                Leg::debit(app(Wallet::class)->settlement(), naira($naira)),
                Leg::credit(app(Wallet::class)->forBusiness($business), naira($naira)),
            ],
            idempotencyKey: "seed-topup-{$business->id}",
        );
    };

    ($this->fund)($this->business);

    $this->storyFor = fn (int $duration = 60) => Story::factory()->live('pro')->create([
        'business_id' => $this->business->id,
        'moderation_status' => Story::MODERATION_APPROVED,
        'duration_seconds' => $duration,
    ]);

    /** A view that has already watched enough to qualify. */
    $this->qualifiedView = fn (Story $story, ?User $user = null) => StoryView::create([
        'story_id' => $story->id,
        'user_id' => ($user ?? $this->customer)->id,
        'viewed_at' => now()->subMinutes(10),
        'watched_seconds' => 9_999,
        'qualified_at' => now(),
    ]);

    $this->balance = fn (AccountKind $kind, $owner = null) => match (true) {
        $kind === AccountKind::UserAvailable => $this->wallet->forUser($owner)->fresh()->balance()->kobo,
        $kind === AccountKind::BusinessAvailable => $this->wallet->forBusiness($owner)->fresh()->balance()->kobo,
        $kind === AccountKind::BusinessHeld => $this->wallet->heldFor($owner)->fresh()->balance()->kobo,
        $kind === AccountKind::PlatformRevenue => $this->wallet->platformRevenue()->fresh()->balance()->kobo,
    };
});

describe('funding a campaign', function () {
    it('moves the whole budget out of the spendable wallet', function () {
        $story = ($this->storyFor)();

        app(FundCampaign::class)($story, naira(300));

        // Reserved, exactly as a sync price is. A campaign can never owe more
        // than was set aside for it.
        expect(($this->balance)(AccountKind::BusinessHeld, $this->business))->toBe(30_000)
            ->and(($this->balance)(AccountKind::BusinessAvailable, $this->business))
            ->toBe(1_000_000 - 30_000);
    });

    it('refuses a budget the wallet cannot cover, and leaves no campaign behind', function () {
        $story = ($this->storyFor)();

        expect(fn () => app(FundCampaign::class)($story, naira(50_000)))
            ->toThrow(App\Domain\Ledger\InsufficientFunds::class);

        // The row and the hold are one transaction. A committed campaign whose
        // hold failed would promise viewers money nobody set aside.
        expect(StoryCampaign::count())->toBe(0);
    });

    it('snapshots the rate, so a later change does not rewrite the deal', function () {
        $story = ($this->storyFor)();
        $campaign = app(FundCampaign::class)($story, naira(300));

        $this->rate->update(['reward_kobo' => 500, 'platform_fee_kobo' => 250]);

        expect($campaign->fresh()->charge()->kobo)->toBe(300);
    });
});

describe('charging a qualified view', function () {
    beforeEach(function () {
        $this->story = ($this->storyFor)();
        $this->campaign = app(FundCampaign::class)($this->story, naira(300));
    });

    it('opens a pending reward and commits the spend', function () {
        $view = ($this->qualifiedView)($this->story);

        $reward = app(ChargeQualifiedView::class)($view);

        expect($reward)->not->toBeNull()
            ->and($reward->amount_kobo)->toBe(200)
            ->and($reward->platform_fee_kobo)->toBe(100)
            ->and($reward->status)->toBe(RewardStatus::Pending)
            ->and($this->campaign->fresh()->spent_kobo)->toBe(300);

        // R1's shape, kept: qualifying credits nothing. The money is still the
        // merchant's held balance until the window closes.
        expect(($this->balance)(AccountKind::UserAvailable, $this->customer))->toBe(0);
    });

    it('pays for a view once, however many heartbeats arrive', function () {
        $view = ($this->qualifiedView)($this->story);

        app(ChargeQualifiedView::class)($view);
        $second = app(ChargeQualifiedView::class)($view);

        expect($second)->toBeNull()
            ->and(StoryViewReward::count())->toBe(1)
            ->and($this->campaign->fresh()->spent_kobo)->toBe(300);
    });

    it('never spends past the budget', function () {
        // Exactly one view's worth.
        $campaign = StoryCampaign::whereKey($this->campaign->id)->first();
        $campaign->update(['budget_kobo' => 300]);

        $first = app(ChargeQualifiedView::class)(($this->qualifiedView)($this->story));
        $second = app(ChargeQualifiedView::class)(
            ($this->qualifiedView)($this->story, User::factory()->create())
        );

        expect($first)->not->toBeNull()
            ->and($second)->toBeNull()
            ->and($campaign->fresh()->spent_kobo)->toBe(300)
            ->and($campaign->fresh()->status)->toBe(StoryCampaign::EXHAUSTED);
    });

    it('stops paying one person once they have had their day\'s worth', function () {
        // Two views' worth of cap, then a third view that must not pay.
        $this->rate->update(['daily_reward_cap_kobo' => 400]);

        foreach (range(1, 3) as $n) {
            $story = ($this->storyFor)();
            app(FundCampaign::class)($story, naira(300));
            app(ChargeQualifiedView::class)(($this->qualifiedView)($story));
        }

        expect(StoryViewReward::where('user_id', $this->customer->id)->count())->toBe(2);
    });

    it('pays nothing while the mechanic is switched off', function () {
        $this->rate->update(['is_active' => false]);

        expect(app(ChargeQualifiedView::class)(($this->qualifiedView)($this->story)))->toBeNull();
    });
});

describe('clearing a view reward', function () {
    beforeEach(function () {
        $this->story = ($this->storyFor)();
        $this->campaign = app(FundCampaign::class)($this->story, naira(300));
        $this->reward = app(ChargeQualifiedView::class)(($this->qualifiedView)($this->story));
    });

    it('splits the charge between the viewer and the platform', function () {
        $this->travel($this->rate->clearance_days + 1)->days();

        expect(app(ClearViewReward::class)($this->reward))->toBeTrue();

        expect(($this->balance)(AccountKind::UserAvailable, $this->customer))->toBe(200)
            ->and(($this->balance)(AccountKind::PlatformRevenue))->toBe(100)
            // Taken out of the hold, and the two credits account for all of it.
            ->and(($this->balance)(AccountKind::BusinessHeld, $this->business))->toBe(30_000 - 300);
    });

    it('will not clear before the window closes', function () {
        expect(app(ClearViewReward::class)($this->reward))->toBeFalse()
            ->and(($this->balance)(AccountKind::UserAvailable, $this->customer))->toBe(0);
    });

    it('pays once even if the sweep runs twice', function () {
        $this->travel($this->rate->clearance_days + 1)->days();

        app(ClearViewReward::class)($this->reward);
        app(ClearViewReward::class)($this->reward->fresh());

        expect(($this->balance)(AccountKind::UserAvailable, $this->customer))->toBe(200);
    });

    it('is queued by the sweeper once matured', function () {
        Queue::fake();

        expect(app(SweepMaturedViewRewards::class)())->toBe(0);

        $this->travel($this->rate->clearance_days + 1)->days();

        expect(app(SweepMaturedViewRewards::class)())->toBe(1);
        Queue::assertPushed(ClearMaturedViewReward::class);
    });
});

describe('settling what a campaign did not spend', function () {
    it('gives the remainder back once nothing is still owed', function () {
        $story = ($this->storyFor)();
        $campaign = app(FundCampaign::class)($story, naira(300), endsAt: now()->addHour());

        $reward = app(ChargeQualifiedView::class)(($this->qualifiedView)($story));

        $this->travel(2)->hours();

        $settle = app(SettleFinishedCampaigns::class);
        $settle->retireElapsed();

        // Still owed: the reward has not cleared, so its money must stay put.
        expect($settle())->toBe(0);

        $this->travel($this->rate->clearance_days + 1)->days();
        app(ClearViewReward::class)($reward->fresh());

        expect($settle())->toBe(1);

        // Everything except the one view that was actually paid for.
        expect(($this->balance)(AccountKind::BusinessHeld, $this->business))->toBe(0)
            ->and(($this->balance)(AccountKind::BusinessAvailable, $this->business))
            ->toBe(1_000_000 - 300);
    });

    it('returns a remainder once, not twice', function () {
        $story = ($this->storyFor)();
        app(FundCampaign::class)($story, naira(300), endsAt: now()->addHour());

        $this->travel(2)->hours();

        $settle = app(SettleFinishedCampaigns::class);
        $settle->retireElapsed();

        expect($settle())->toBe(1)
            ->and($settle())->toBe(0)
            // Returning it twice would mint money.
            ->and(($this->balance)(AccountKind::BusinessAvailable, $this->business))->toBe(1_000_000);
    });
});

describe('solvency', function () {
    it('hides a merchant who cannot afford a sync from Discover', function () {
        $broke = Business::factory()->create();
        $broke->targetInterests()->attach($this->interest);

        Sanctum::actingAs($this->customer, ['profile:customer']);

        $names = collect($this->getJson('/api/v1/customer/discover')->json('data'))
            ->pluck('name');

        // Offering a merchant who cannot pay means the customer picks them and
        // the accept fails at the last step.
        expect($names)->toContain($this->business->name)
            ->and($names)->not->toContain($broke->name);
    });

    it('turns an unfunded merchant away from posting', function () {
        $broke = Business::factory()->create();

        Sanctum::actingAs($broke->user, ['profile:business']);

        $this->postJson('/api/v1/business/stories/upload-intent', [])->assertStatus(402);
    });
});

it('leaves the ledger balanced after a campaign runs its course', function () {
    $story = ($this->storyFor)();
    app(FundCampaign::class)($story, naira(300), endsAt: now()->addHour());

    // All five while the campaign is still running. Advancing the clock inside
    // the loop would end the campaign and the later views would correctly pay
    // nothing, which is not what this test is about.
    $rewards = collect(range(1, 5))->map(fn () => app(ChargeQualifiedView::class)(
        ($this->qualifiedView)($story, User::factory()->create())
    ));

    expect($rewards->filter())->toHaveCount(5);

    $this->travel($this->rate->clearance_days + 1)->days();

    $rewards->each(fn (StoryViewReward $reward) => app(ClearViewReward::class)($reward->fresh()));

    $settle = app(SettleFinishedCampaigns::class);
    $settle->retireElapsed();
    $settle();

    // The real proof. Every balance recomputed from the entries, and the whole
    // ledger summing to zero, is what says no money was created or destroyed.
    expect(app(ReconcileLedger::class)()->isSound())->toBeTrue();
});
