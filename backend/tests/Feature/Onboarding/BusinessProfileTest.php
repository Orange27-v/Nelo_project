<?php

declare(strict_types=1);

use App\Models\Business;
use App\Models\Consent;
use App\Models\Interest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->user = User::factory()->create();
    Sanctum::actingAs($this->user, ['profile:customer']);

    Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion']);
});

$payload = [
    'name' => 'Emeka Fashions',
    'category' => 'Fashion & Apparel',
    'state' => 'Lagos',
    'lga' => 'Ikeja',
];

it('attaches a business to an existing account rather than making a second one', function () use ($payload) {
    $this->postJson('/api/v1/business-profile', $payload)
        ->assertCreated()
        ->assertJsonPath('profile', 'business')
        ->assertJsonPath('business.name', 'Emeka Fashions');

    // One person, one phone, one account — the whole point of the model.
    expect(User::count())->toBe(1)
        ->and(Business::sole()->user_id)->toBe($this->user->id);
});

it('is reachable with a customer token, since a business token cannot exist yet', function () use ($payload) {
    $this->postJson('/api/v1/business-profile', $payload)->assertCreated();
});

it('issues a business token that reaches business routes', function () use ($payload) {
    $token = $this->postJson('/api/v1/business-profile', $payload)->json('token');

    expect($token)->toBeString();

    $abilities = $this->user->fresh()->tokens()->latest('id')->first()->abilities;

    expect($abilities)->toBe(['profile:business']);
});

it('records the merchant terms separately from the customer ones', function () use ($payload) {
    $this->postJson('/api/v1/business-profile', $payload)->assertCreated();

    // The two sides agree to different bargains: one is paid, one pays.
    expect(Consent::sole()->document_id)->toBe('terms.business')
        ->and(Consent::sole()->audience)->toBe('business');
});

it('stores the audience the merchant wants to reach', function () use ($payload) {
    $this->postJson('/api/v1/business-profile', [...$payload, 'audience' => ['fashion']])
        ->assertCreated();

    expect(Business::sole()->targetInterests->pluck('slug')->all())->toBe(['fashion']);
});

it('refuses a second business on the same account', function () use ($payload) {
    $this->postJson('/api/v1/business-profile', $payload)->assertCreated();

    $this->postJson('/api/v1/business-profile', $payload)
        ->assertStatus(409)
        ->assertJsonPath('error', 'business_profile_exists');

    expect(Business::count())->toBe(1);
});

it('leaves nothing behind when the request is incomplete', function () {
    $this->postJson('/api/v1/business-profile', ['name' => 'Emeka Fashions'])
        ->assertStatus(422);

    expect(Business::count())->toBe(0)
        ->and(Consent::count())->toBe(0);
});

describe('switching between profiles', function () use ($payload) {
    it('swaps the active profile and re-issues the token', function () use ($payload) {
        $this->postJson('/api/v1/business-profile', $payload)->assertCreated();

        Sanctum::actingAs($this->user->fresh(), ['profile:business']);

        $this->postJson('/api/v1/auth/switch-profile')
            ->assertOk()
            ->assertJsonPath('profile', 'customer');

        expect($this->user->fresh()->active_profile)->toBe('customer');
    });

    it('will not switch to a business that does not exist', function () {
        $this->postJson('/api/v1/auth/switch-profile')
            ->assertStatus(409)
            ->assertJsonPath('error', 'no_business_profile');
    });
});
