<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Stories\BuildRecommendedFeed;
use App\Domain\Stories\FundCampaign;
use App\Models\Business;
use App\Models\Interest;
use App\Models\Story;
use App\Models\StoryView;
use App\Models\User;
use App\Models\ViewRate;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->interestTech = Interest::factory()->create(['slug' => 'tech', 'name' => 'Technology']);
    $this->interestFashion = Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion']);

    $this->customer = User::factory()->create();
    $this->customer->interests()->attach($this->interestTech);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchantUser->id]);
    $this->business->targetInterests()->attach($this->interestTech);

    // Fund merchant
    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit(app(Wallet::class)->settlement(), naira(10_000)),
            Leg::credit(app(Wallet::class)->forBusiness($this->business), naira(10_000)),
        ],
        idempotencyKey: "seed-topup-recs-{$this->business->id}",
    );

    $this->asCustomer = fn () => Sanctum::actingAs($this->customer, ['profile:customer']);
});

describe('story recommendation algorithm', function () {
    it('ranks pinned stories first regardless of other attributes', function () {
        ($this->asCustomer)();

        // Story 1: Free tier, low engagement, but pinned until tomorrow
        $pinnedStory = Story::factory()->live('free')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'pinned_until' => now()->addDay(),
            'published_at' => now()->subHours(10),
        ]);

        // Story 2: Pro tier, brand new, but not pinned
        $freshProStory = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'pinned_until' => null,
            'published_at' => now(),
        ]);

        $feed = $this->getJson('/api/v1/customer/stories')->assertOk();
        $items = $feed->json('data');

        expect($items)->toHaveCount(2)
            ->and($items[0]['id'])->toBe($pinnedStory->id)
            ->and($items[1]['id'])->toBe($freshProStory->id);
    });

    it('prioritizes unseen stories ahead of stories already viewed today', function () {
        ($this->asCustomer)();

        // Story 1: Pro tier, but already viewed by customer 2 hours ago
        $viewedStory = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'published_at' => now()->subHours(2),
        ]);
        StoryView::create([
            'story_id' => $viewedStory->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subHours(2),
            'watched_seconds' => 30,
            'qualified_at' => now()->subHours(2),
        ]);

        // Story 2: Standard story, unseen
        $unseenStory = Story::factory()->live('starter')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'published_at' => now()->subHours(5),
        ]);

        $feed = $this->getJson('/api/v1/customer/stories')->assertOk();
        $items = $feed->json('data');

        expect($items)->toHaveCount(2)
            ->and($items[0]['id'])->toBe($unseenStory->id)
            ->and($items[1]['id'])->toBe($viewedStory->id);
    });

    it('ranks higher advertiser tier above lower advertiser tier when all else is equal', function () {
        ($this->asCustomer)();

        // Published at exact same time
        $fixedTime = now()->subHours(1);

        $freeStory = Story::factory()->live('free')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'plan_tier' => 'free',
            'published_at' => $fixedTime,
        ]);

        $proStory = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'plan_tier' => 'pro',
            'published_at' => $fixedTime,
        ]);

        $feed = $this->getJson('/api/v1/customer/stories')->assertOk();
        $items = $feed->json('data');

        expect($items)->toHaveCount(2)
            ->and($items[0]['id'])->toBe($proStory->id)
            ->and($items[1]['id'])->toBe($freeStory->id);
    });

    it('ranks newer stories above older stories via recency decay formula', function () {
        ($this->asCustomer)();

        // Same plan tier, but one is brand new and other is 20 hours old
        $olderStory = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'published_at' => now()->subHours(20),
        ]);

        $freshStory = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'published_at' => now()->subMinutes(10),
        ]);

        $feed = $this->getJson('/api/v1/customer/stories')->assertOk();
        $items = $feed->json('data');

        expect($items)->toHaveCount(2)
            ->and($items[0]['id'])->toBe($freshStory->id)
            ->and($items[1]['id'])->toBe($olderStory->id);
    });

    it('ranks stories with high completion rates higher than skipped stories', function () {
        ($this->asCustomer)();

        $fixedTime = now()->subHours(3);

        // Story with high completion: 10 views, 10 qualified (100% completion)
        $highCompletionStory = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'view_count' => 10,
            'published_at' => $fixedTime,
        ]);
        for ($i = 0; $i < 10; $i++) {
            $viewer = User::factory()->create();
            StoryView::create([
                'story_id' => $highCompletionStory->id,
                'user_id' => $viewer->id,
                'viewed_at' => $fixedTime,
                'watched_seconds' => 30,
                'qualified_at' => $fixedTime,
            ]);
        }

        // Story with low completion: 10 views, 0 qualified (0% completion - people skipped)
        $lowCompletionStory = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'view_count' => 10,
            'published_at' => $fixedTime,
        ]);
        for ($i = 0; $i < 10; $i++) {
            $viewer = User::factory()->create();
            StoryView::create([
                'story_id' => $lowCompletionStory->id,
                'user_id' => $viewer->id,
                'viewed_at' => $fixedTime,
                'watched_seconds' => 2,
                'qualified_at' => null,
            ]);
        }

        $feed = $this->getJson('/api/v1/customer/stories')->assertOk();
        $items = $feed->json('data');

        expect($items)->toHaveCount(2)
            ->and($items[0]['id'])->toBe($highCompletionStory->id)
            ->and($items[1]['id'])->toBe($lowCompletionStory->id);
    });
});
