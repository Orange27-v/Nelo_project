<?php

declare(strict_types=1);

use App\Domain\Ledger\AccountKind;
use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\RewardStatus;
use App\Domain\Stories\FundCampaign;
use App\Models\Business;
use App\Models\Interest;
use App\Models\Story;
use App\Models\StoryCampaign;
use App\Models\StoryView;
use App\Models\StoryViewReward;
use App\Models\User;
use App\Models\UserDevice;
use App\Models\ViewRate;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->wallet = app(Wallet::class);

    $this->interest = Interest::factory()->create(['slug' => 'tech', 'name' => 'Technology']);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchantUser->id]);
    $this->business->targetInterests()->attach($this->interest);

    $this->customer = User::factory()->create();
    $this->customer->interests()->attach($this->interest);

    $this->rate = ViewRate::create(['is_active' => true] + ViewRate::DEFAULTS);

    // Fund merchant
    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit(app(Wallet::class)->settlement(), naira(10_000)),
            Leg::credit(app(Wallet::class)->forBusiness($this->business), naira(10_000)),
        ],
        idempotencyKey: "seed-topup-claim-{$this->business->id}",
    );

    $this->story = Story::factory()->live('pro')->create([
        'business_id' => $this->business->id,
        'moderation_status' => Story::MODERATION_APPROVED,
        'duration_seconds' => 30,
    ]);

    $this->campaign = app(FundCampaign::class)($this->story, naira(300));

    $this->asCustomer = fn () => Sanctum::actingAs($this->customer, ['profile:customer']);
});

describe('story reward claim endpoint', function () {
    it('refuses claim if the user has not watched to qualification', function () {
        ($this->asCustomer)();

        // User opens story but has not completed watch duration
        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now(),
            'watched_seconds' => 10,
            'qualified_at' => null,
        ]);

        $response = $this->postJson("/api/v1/customer/stories/{$this->story->id}/claim");

        $response->assertStatus(422)
            ->assertJsonPath('success', false);
    });

    it('successfully claims reward when completed', function () {
        ($this->asCustomer)();

        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subMinutes(1),
            'watched_seconds' => 30,
            'qualified_at' => now(),
        ]);

        $response = $this->postJson("/api/v1/customer/stories/{$this->story->id}/claim");

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('reward_kobo', 200)
            ->assertJsonPath('status', 'pending');

        expect(StoryViewReward::where('user_id', $this->customer->id)->count())->toBe(1)
            ->and($this->campaign->fresh()->spent_kobo)->toBe(300);
    });

    it('blocks double claim attempts', function () {
        ($this->asCustomer)();

        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subMinutes(1),
            'watched_seconds' => 30,
            'qualified_at' => now(),
        ]);

        $this->postJson("/api/v1/customer/stories/{$this->story->id}/claim")->assertOk();

        // Second attempt must fail with 409 Conflict
        $second = $this->postJson("/api/v1/customer/stories/{$this->story->id}/claim");

        $second->assertStatus(409)
            ->assertJsonPath('success', false);

        expect(StoryViewReward::where('user_id', $this->customer->id)->count())->toBe(1);
    });

    it('refuses claim when campaign budget is exhausted', function () {
        ($this->asCustomer)();

        $this->campaign->update([
            'budget_kobo' => 300,
            'spent_kobo' => 300,
            'status' => StoryCampaign::EXHAUSTED,
        ]);

        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subMinutes(1),
            'watched_seconds' => 30,
            'qualified_at' => now(),
        ]);

        $response = $this->postJson("/api/v1/customer/stories/{$this->story->id}/claim");

        $response->assertStatus(410)
            ->assertJsonPath('success', false);
    });

    it('reflects reward claim status in the feed', function () {
        ($this->asCustomer)();

        // Feed before claim: has_reward is true, already_claimed is false
        $feed = $this->getJson('/api/v1/customer/stories');
        $feed->assertOk();
        $item = collect($feed->json('data'))->firstWhere('id', $this->story->id);
        expect($item['reward']['has_reward'])->toBeTrue()
            ->and($item['reward']['already_claimed'])->toBeFalse()
            ->and($item['reward']['amount_kobo'])->toBe(200);

        // Claim reward
        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subMinutes(1),
            'watched_seconds' => 30,
            'qualified_at' => now(),
        ]);
        $this->postJson("/api/v1/customer/stories/{$this->story->id}/claim")->assertOk();

        // Feed after claim: has_reward is true, already_claimed is true
        $feedAfter = $this->getJson('/api/v1/customer/stories');
        $itemAfter = collect($feedAfter->json('data'))->firstWhere('id', $this->story->id);
        expect($itemAfter['reward']['already_claimed'])->toBeTrue();
    });

    it('blocks claims from emulators or virtual environments', function () {
        ($this->asCustomer)();

        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subMinutes(1),
            'watched_seconds' => 30,
            'qualified_at' => now(),
        ]);

        $response = $this->postJson(
            "/api/v1/customer/stories/{$this->story->id}/claim",
            [],
            ['X-Device-Is-Physical' => '0']
        );

        $response->assertStatus(403)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Rewards are only available on physical mobile devices.');

        expect(StoryViewReward::where('user_id', $this->customer->id)->count())->toBe(0);
    });

    it('blocks multi-account reward claims on the same device fingerprint within cooldown window', function () {
        ($this->asCustomer)();

        // First user account claims on this device fingerprint
        $otherUser = User::factory()->create();
        UserDevice::create([
            'user_id' => $otherUser->id,
            'device_fingerprint' => 'shared-device-hardware-hash-1234',
            'platform' => 'android',
            'is_physical' => true,
            'first_seen_at' => now()->subDays(1),
            'last_active_at' => now()->subHours(2),
            'last_claimed_at' => now()->subHours(2),
        ]);

        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subMinutes(1),
            'watched_seconds' => 30,
            'qualified_at' => now(),
        ]);

        // Second user tries to claim from the exact same device fingerprint
        $response = $this->postJson(
            "/api/v1/customer/stories/{$this->story->id}/claim",
            [],
            [
                'X-Device-Fingerprint' => 'shared-device-hardware-hash-1234',
                'X-Device-Is-Physical' => '1',
            ]
        );

        $response->assertStatus(403)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Multiple accounts detected on this device. Claim blocked.');

        expect(StoryViewReward::where('user_id', $this->customer->id)->count())->toBe(0);
    });

    it('records and binds user device on successful claim', function () {
        ($this->asCustomer)();

        StoryView::create([
            'story_id' => $this->story->id,
            'user_id' => $this->customer->id,
            'viewed_at' => now()->subMinutes(1),
            'watched_seconds' => 30,
            'qualified_at' => now(),
        ]);

        $response = $this->postJson(
            "/api/v1/customer/stories/{$this->story->id}/claim",
            [],
            [
                'X-Device-Fingerprint' => 'legit-device-hardware-hash-9999',
                'X-Device-Is-Physical' => '1',
                'X-Device-Platform' => 'android',
                'X-Device-Model' => 'Samsung Galaxy S23',
            ]
        );

        $response->assertOk()
            ->assertJsonPath('success', true);

        $device = UserDevice::where('user_id', $this->customer->id)
            ->where('device_fingerprint', 'legit-device-hardware-hash-9999')
            ->first();

        expect($device)->not->toBeNull()
            ->and($device->platform)->toBe('android')
            ->and($device->device_model)->toBe('Samsung Galaxy S23')
            ->and($device->is_physical)->toBeTrue()
            ->and($device->last_claimed_at)->not->toBeNull();
    });
});
