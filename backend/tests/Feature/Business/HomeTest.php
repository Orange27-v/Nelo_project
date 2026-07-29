<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Models\Business;
use App\Models\Connection;
use App\Models\SyncRequest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->wallet = app(Wallet::class);

    $this->merchant = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchant->id]);

    Sanctum::actingAs($this->merchant, ['profile:business']);

    $this->fund = function (string $naira) {
        app(PostTransaction::class)(
            type: 'topup',
            legs: [
                Leg::debit($this->wallet->settlement(), naira($naira)),
                Leg::credit($this->wallet->forBusiness($this->business), naira($naira)),
            ],
            idempotencyKey: "seed-{$naira}",
        );
    };

    $this->ask = function (string $status, string $initiator = SyncRequest::FROM_BUSINESS) {
        return SyncRequest::factory()->create([
            'business_id' => $this->business->id,
            'user_id' => User::factory()->create()->id,
            'initiator' => $initiator,
            'status' => $status,
            'opens_reward' => true,
        ]);
    };
});

it('answers how many more syncs the balance buys', function () {
    ($this->fund)('1000');

    $wallet = $this->getJson('/api/v1/business/home')->assertOk()->json('wallet');

    $price = (int) config('nelo.sync_price_kobo');

    // A merchant plans in customers, not in naira. Making them divide ₦1,000
    // by ₦36 to answer "how many more people?" is arithmetic the server can
    // do properly.
    expect($wallet['syncs_affordable'])->toBe(intdiv(100000, $price))
        ->and($wallet['available_kobo'])->toBe(100000);
});

it('reports no acceptance rate at all before anything is answered', function () {
    ($this->ask)(SyncRequest::PENDING);

    // "0%" and "no data" are different claims, and only the second is true
    // for a merchant who has just started.
    expect($this->getJson('/api/v1/business/home')->json('summary.acceptance_rate'))
        ->toBeNull();
});

it('computes acceptance out of answered asks, not sent ones', function () {
    ($this->ask)(SyncRequest::ACCEPTED);
    ($this->ask)(SyncRequest::ACCEPTED);
    ($this->ask)(SyncRequest::DECLINED);
    // Still pending, so it is not an answer either way and must not drag the
    // rate down for a customer who simply has not looked yet.
    ($this->ask)(SyncRequest::PENDING);

    expect($this->getJson('/api/v1/business/home')->json('summary.acceptance_rate'))
        ->toBe(67);
});

it('separates asks waiting on the merchant from asks they sent', function () {
    ($this->ask)(SyncRequest::PENDING, SyncRequest::FROM_CUSTOMER);
    ($this->ask)(SyncRequest::PENDING, SyncRequest::FROM_CUSTOMER);
    ($this->ask)(SyncRequest::PENDING);

    $summary = $this->getJson('/api/v1/business/home')->assertOk()->json('summary');

    // The badge counts work to do, not work sent.
    expect($summary['requests_awaiting_you'])->toBe(2)
        ->and($summary['requests_you_sent'])->toBe(1);
});

it('counts only standing connections as synced customers', function () {
    Connection::factory()->create([
        'business_id' => $this->business->id,
        'user_id' => User::factory()->create()->id,
        'status' => Connection::ACTIVE,
    ]);

    Connection::factory()->create([
        'business_id' => $this->business->id,
        'user_id' => User::factory()->create()->id,
        'status' => 'broken',
    ]);

    expect($this->getJson('/api/v1/business/home')->json('summary.synced_customers'))
        ->toBe(1);
});

it('never puts a phone number on the dashboard', function () {
    $customer = User::factory()->create(['name' => 'Chinedu', 'phone' => '+2348031234567']);

    Connection::factory()->create([
        'business_id' => $this->business->id,
        'user_id' => $customer->id,
        'status' => Connection::ACTIVE,
    ]);

    $response = $this->getJson('/api/v1/business/home')->assertOk();

    // The number was disclosed once, at acceptance, with a record written.
    // Repeating it on a dashboard would be a second disclosure with no second
    // consent behind it.
    $response->assertJsonPath('recent.0.name', 'Chinedu');
    expect($response->getContent())->not->toContain('+2348031234567');
});

it('is closed to a customer token', function () {
    Sanctum::actingAs(User::factory()->create(), ['profile:customer']);

    $this->getJson('/api/v1/business/home')->assertForbidden();
});
