<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Models\Business;
use App\Models\ContactDisclosure;
use App\Models\Interest;
use App\Models\SyncRequest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

/**
 * The rule this whole product rests on:
 *
 *   A business never receives a customer's phone number before that customer
 *   has accepted.
 *
 * A business paying to reach people is not a business being handed a contact
 * list. These tests read every merchant-facing response as raw JSON and look
 * for the number anywhere in it, rather than checking named fields — a leak
 * through a relationship somebody eager-loaded would pass a field-by-field
 * assertion and fail this one.
 */
beforeEach(function () {
    $interest = Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion']);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchantUser->id]);
    $this->business->targetInterests()->attach($interest);

    $this->customer = User::factory()->create(['phone' => '+2348031234567']);
    $this->customer->interests()->attach($interest);

    // Funded, so a hold is not failing for the wrong reason.
    $wallet = app(Wallet::class);
    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit($wallet->settlement(), naira(1_000)),
            Leg::credit($wallet->forBusiness($this->business), naira(1_000)),
        ],
        idempotencyKey: 'seed',
    );

    $this->asMerchant = fn () => Sanctum::actingAs($this->merchantUser, ['profile:business']);
    $this->asCustomer = fn () => Sanctum::actingAs($this->customer, ['profile:customer']);
});

it('never puts a customer phone number in lead search', function () {
    ($this->asMerchant)();

    $response = $this->getJson('/api/v1/business/leads');

    $response->assertOk()->assertJsonCount(1, 'data');

    // Anywhere in the payload, in any spelling.
    expect($response->getContent())
        ->not->toContain('+2348031234567')
        ->not->toContain('2348031234567')
        ->not->toContain('08031234567');
});

it('gives the merchant enough to target without identifying anyone', function () {
    ($this->asMerchant)();

    $this->getJson('/api/v1/business/leads')
        ->assertJsonPath('data.0.id', $this->customer->id)
        ->assertJsonPath('data.0.name', $this->customer->name)
        ->assertJsonPath('data.0.city', $this->customer->lga)
        ->assertJsonMissingPath('data.0.phone');
});

it('never puts a phone number in a pending request', function () {
    ($this->asMerchant)();
    $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]])
        ->assertCreated();

    // The merchant asked. Nothing has been agreed, so nothing is disclosed.
    $response = $this->getJson('/api/v1/business/syncs/requests');

    expect($response->getContent())->not->toContain('2348031234567');
    expect(ContactDisclosure::count())->toBe(0);
});

it('releases the number only once the customer accepts', function () {
    ($this->asMerchant)();
    $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

    $request = SyncRequest::sole();

    ($this->asCustomer)();
    $this->postJson("/api/v1/customer/syncs/requests/{$request->id}/accept")->assertOk();

    ($this->asMerchant)();
    $response = $this->getJson('/api/v1/business/syncs/connections');

    expect($response->getContent())->toContain('+2348031234567');
});

it('records both disclosures, because a mutual sync is mutual', function () {
    ($this->asMerchant)();
    $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

    ($this->asCustomer)();
    $this->postJson('/api/v1/customer/syncs/requests/'.SyncRequest::sole()->id.'/accept');

    // Each side saved the other, so each side received a number. Both are
    // evidence, and a regulator asking "who has this number" needs both.
    expect(ContactDisclosure::count())->toBe(2);

    $toBusiness = ContactDisclosure::where('recipient_type', $this->business->getMorphClass())->sole();

    expect($toBusiness->subject_id)->toBe($this->customer->id)
        ->and($toBusiness->basis)->toBe(ContactDisclosure::BASIS_MUTUAL_SYNC)
        ->and($toBusiness->disclosed_at)->not->toBeNull();
});

it('does not disclose again when the connection is re-read', function () {
    ($this->asMerchant)();
    $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

    ($this->asCustomer)();
    $this->postJson('/api/v1/customer/syncs/requests/'.SyncRequest::sole()->id.'/accept');

    ($this->asMerchant)();
    $this->getJson('/api/v1/business/syncs/connections');
    $this->getJson('/api/v1/business/syncs/connections');

    // Re-reading a contact the device lost is ordinary. It is not a second
    // disclosure, and logging it as one would make the audit trail noise.
    expect(ContactDisclosure::count())->toBe(2);
});

it('keeps the number out of reach of a merchant who is not party to it', function () {
    ($this->asMerchant)();
    $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

    ($this->asCustomer)();
    $this->postJson('/api/v1/customer/syncs/requests/'.SyncRequest::sole()->id.'/accept');

    // A different merchant, connected to nobody.
    $otherUser = User::factory()->create();
    Business::factory()->create(['user_id' => $otherUser->id]);
    Sanctum::actingAs($otherUser, ['profile:business']);

    $response = $this->getJson('/api/v1/business/syncs/connections');

    $response->assertOk();
    expect($response->getContent())->not->toContain('2348031234567');
});
