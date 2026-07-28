<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\RewardStatus;
use App\Models\Business;
use App\Models\Connection;
use App\Models\Reward;
use App\Models\SyncRequest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->customer = User::factory()->create();
    Sanctum::actingAs($this->customer, ['profile:customer']);

    $this->openReward = function (array $attributes = []) {
        $connection = Connection::factory()->create([
            'user_id' => $this->customer->id,
        ]);

        return Reward::create([
            'connection_id' => $connection->id,
            'user_id' => $this->customer->id,
            'business_id' => $connection->business_id,
            'amount_kobo' => 2_500,
            'sync_price_kobo' => 3_600,
            'status' => RewardStatus::Pending,
            'synced_at' => now(),
            'clears_at' => now()->addDays(5),
            ...$attributes,
        ]);
    };
});

it('answers the whole screen in one call', function () {
    // Four round trips before anything renders, on a mobile network, is the
    // thing this endpoint exists to avoid.
    $this->getJson('/api/v1/customer/home')
        ->assertOk()
        ->assertJsonStructure([
            'wallet' => ['available_kobo', 'pending_kobo', 'can_withdraw'],
            'summary' => [
                'active_connections',
                'pending_rewards',
                'requests_awaiting_you',
                'reward_kobo',
                'clearance_days',
            ],
            'activity',
        ]);
});

it('derives the pending figure rather than storing it', function () {
    ($this->openReward)();

    // R8: summed from pending rewards, never held as a second number that
    // could drift from the ledger.
    $this->getJson('/api/v1/customer/home')
        ->assertJsonPath('wallet.pending_kobo', 2_500)
        ->assertJsonPath('wallet.available_kobo', 0)
        ->assertJsonPath('summary.pending_rewards', 1);
});

it('counts only requests waiting on the customer', function () {
    SyncRequest::factory()->create([
        'user_id' => $this->customer->id,
        'initiator' => SyncRequest::FROM_BUSINESS,
    ]);

    // One the customer sent themselves does not belong on their own badge.
    SyncRequest::factory()->fromCustomer()->create([
        'user_id' => $this->customer->id,
    ]);

    $this->getJson('/api/v1/customer/home')
        ->assertJsonPath('summary.requests_awaiting_you', 1);
});

it('says whether a withdrawal is even possible', function () {
    $wallet = app(Wallet::class);

    app(PostTransaction::class)(
        type: 'seed',
        legs: [
            Leg::debit($wallet->settlement(), naira(1_000)),
            Leg::credit($wallet->forUser($this->customer), naira(1_000)),
        ],
        idempotencyKey: 'seed',
    );

    $this->getJson('/api/v1/customer/home')
        ->assertJsonPath('wallet.can_withdraw', true)
        ->assertJsonPath('wallet.available_kobo', 100_000);
});

it('reads the activity feed as a story about connections', function () {
    $reward = ($this->openReward)();

    $this->getJson('/api/v1/customer/home')
        ->assertJsonPath('activity.0.business', $reward->business->name)
        ->assertJsonPath('activity.0.status', 'pending')
        ->assertJsonPath('activity.0.days_remaining', 5);
});

it('refuses a business token', function () {
    $merchant = User::factory()->create();
    Business::factory()->create(['user_id' => $merchant->id]);

    Sanctum::actingAs($merchant, ['profile:business']);

    $this->getJson('/api/v1/customer/home')->assertForbidden();
});
