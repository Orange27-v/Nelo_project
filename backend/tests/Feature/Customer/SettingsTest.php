<?php

declare(strict_types=1);

use App\Models\Business;
use App\Models\Interest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

/**
 * The customer's reach controls.
 *
 * These are consent, not preferences, so the tests are about what happens to
 * businesses that were relying on the old answer.
 */
beforeEach(function () {
    $this->interest = Interest::factory()->create(['slug' => 'fashion']);

    $this->customer = User::factory()->create([
        'allow_syncing' => true,
        'pause_earnings' => false,
        'contact_permission' => true,
        'phone_verified_at' => now(),
    ]);

    $this->customer->interests()->sync([$this->interest->id]);

    $this->business = Business::factory()->create();
    $this->business->targetInterests()->sync([$this->interest->id]);
});

it('takes the account out of lead search when syncing is turned off', function () {
    Sanctum::actingAs($this->customer, ['profile:customer']);

    expect($this->customer->isReachable())->toBeTrue();

    $this->putJson('/api/v1/customer/settings', ['allow_syncing' => false])
        ->assertOk();

    // One switch, every business at once. A withdrawal of consent that only
    // applied to businesses the customer had already met would not be one.
    expect($this->customer->fresh()->isReachable())->toBeFalse();
});

it('changes one switch without disturbing the other', function () {
    Sanctum::actingAs($this->customer, ['profile:customer']);

    $this->putJson('/api/v1/customer/settings', ['pause_earnings' => true])
        ->assertOk();

    $fresh = $this->customer->fresh();

    // A payload that omitted `allow_syncing` must not be read as "off". That
    // would silently re-open somebody to businesses they had shut out, or
    // shut out ones they had not.
    expect($fresh->pause_earnings)->toBeTrue()
        ->and($fresh->allow_syncing)->toBeTrue();
});

it('returns the session so the app never guesses at the new state', function () {
    Sanctum::actingAs($this->customer, ['profile:customer']);

    $this->putJson('/api/v1/customer/settings', ['allow_syncing' => false])
        ->assertOk()
        ->assertJsonStructure(['user', 'next_step']);
});

it('rejects anything that is not a boolean', function () {
    Sanctum::actingAs($this->customer, ['profile:customer']);

    $this->putJson('/api/v1/customer/settings', ['allow_syncing' => 'maybe'])
        ->assertStatus(422);
});

it('is not reachable without a token', function () {
    $this->putJson('/api/v1/customer/settings', ['allow_syncing' => false])
        ->assertUnauthorized();
});
