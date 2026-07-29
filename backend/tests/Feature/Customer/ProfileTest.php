<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\BreakConnection;
use App\Domain\Rewards\ClearReward;
use App\Domain\Rewards\ConnectionBreak;
use App\Domain\Rewards\OpenReward;
use App\Models\Business;
use App\Models\Connection;
use App\Models\Consent;
use App\Models\ContactDisclosure;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

/**
 * The customer's own profile.
 *
 * Rewards here are opened through the real domain action rather than inserted,
 * so the figures on this screen are checked against the same state the ledger
 * produced. A profile that agreed with a hand-built row but not with the
 * ledger would be worse than no test.
 */
beforeEach(function () {
    $this->wallet = app(Wallet::class);

    $this->customer = User::factory()->create();
    $this->business = Business::factory()->create();

    // A funded merchant, so holds do not fail for the wrong reason.
    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit($this->wallet->settlement(), naira(10_000)),
            Leg::credit($this->wallet->forBusiness($this->business), naira(10_000)),
        ],
        idempotencyKey: 'seed-topup',
    );

    Sanctum::actingAs($this->customer, ['profile:customer']);

    // A different business each time, because a customer earns at most once
    // per business ever (R7) — two syncs with one merchant would open one
    // reward and the totals here would be measuring the wrong thing.
    $this->sync = function () {
        $business = Business::factory()->create();

        app(PostTransaction::class)(
            type: 'topup',
            legs: [
                Leg::debit($this->wallet->settlement(), naira(10_000)),
                Leg::credit($this->wallet->forBusiness($business), naira(10_000)),
            ],
            idempotencyKey: "seed-topup-{$business->id}",
        );

        $connection = Connection::factory()->create([
            'user_id' => $this->customer->id,
            'business_id' => $business->id,
            'synced_at' => now(),
        ]);

        return [$connection, app(OpenReward::class)($connection)];
    };
});

it('counts only cleared money as earned', function () {
    [, $first] = ($this->sync)();
    [, $second] = ($this->sync)();

    // Past the window, so the two above can genuinely clear. ClearReward
    // refuses to clear early, which is the point of the rule.
    $this->travel((int) config('nelo.clearance_days') + 1)->days();

    app(ClearReward::class)($first->fresh());
    app(ClearReward::class)($second->fresh());

    // Opened after the jump, so this one is still inside its own window.
    ($this->sync)();

    $activity = $this->getJson('/api/v1/customer/profile')
        ->assertOk()
        ->json('activity');

    $reward = (int) config('nelo.reward_kobo');

    // Pending money is not earned yet — it becomes theirs only if the
    // connection holds. Counting it in a lifetime total would count it twice
    // on the day it clears.
    expect($activity['total_earned_kobo'])->toBe($reward * 2)
        ->and($activity['pending_kobo'])->toBe($reward)
        ->and($activity['pending_syncs'])->toBe(1)
        ->and($activity['total_syncs'])->toBe(3);
});

it('leaves a forfeited reward out of earnings entirely', function () {
    [$connection] = ($this->sync)();

    app(BreakConnection::class)($connection, ConnectionBreak::CustomerUnsynced);

    $activity = $this->getJson('/api/v1/customer/profile')
        ->assertOk()
        ->json('activity');

    expect($activity['total_earned_kobo'])->toBe(0)
        ->and($activity['pending_kobo'])->toBe(0)
        // The connection still counts: it happened, and the history is the
        // customer's to see even though the money is gone.
        ->and($activity['total_syncs'])->toBe(1)
        ->and($activity['active_syncs'])->toBe(0);
});

it('reports the consent on record and whether it is still current', function () {
    Consent::factory()->create([
        'user_id' => $this->customer->id,
        'audience' => 'customer',
        'document_id' => 'terms',
        'version' => (string) config('nelo.legal_version'),
        'accepted_at' => now()->subMonth(),
    ]);

    $consent = $this->getJson('/api/v1/customer/profile')
        ->assertOk()
        ->json('consent');

    expect($consent['is_current'])->toBeTrue()
        ->and($consent['document_id'])->toBe('terms');
});

it('marks consent as stale once the terms move', function () {
    Consent::factory()->create([
        'user_id' => $this->customer->id,
        'audience' => 'customer',
        'version' => 'v0-ancient',
        'accepted_at' => now()->subYear(),
    ]);

    // The app re-prompts on this rather than on a constant it shipped, so new
    // terms take effect without waiting for an app release.
    expect($this->getJson('/api/v1/customer/profile')->json('consent.is_current'))
        ->toBeFalse();
});

it('ignores consent that has been withdrawn', function () {
    Consent::factory()->create([
        'user_id' => $this->customer->id,
        'audience' => 'customer',
        'version' => (string) config('nelo.legal_version'),
        'accepted_at' => now()->subMonth(),
        'withdrawn_at' => now()->subDay(),
    ]);

    expect($this->getJson('/api/v1/customer/profile')->json('consent'))
        ->toBeNull();
});

it('tells the customer how many times their number has been released', function () {
    [$connection] = ($this->sync)();

    ContactDisclosure::create([
        'subject_type' => $this->customer->getMorphClass(),
        'subject_id' => $this->customer->id,
        'recipient_type' => $this->business->getMorphClass(),
        'recipient_id' => $this->business->id,
        'connection_id' => $connection->id,
        'disclosed_at' => now(),
    ]);

    // Deliberately the `subject` side: this is "who has my number", not
    // "whose numbers do I have".
    expect($this->getJson('/api/v1/customer/profile')->json('disclosures'))
        ->toBe(1);
});

it('is closed to a business token', function () {
    $merchant = User::factory()->create();
    Business::factory()->create(['user_id' => $merchant->id]);

    Sanctum::actingAs($merchant, ['profile:business']);

    $this->getJson('/api/v1/customer/profile')->assertForbidden();
});
