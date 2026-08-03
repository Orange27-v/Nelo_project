<?php

declare(strict_types=1);

use App\Models\Admin;
use App\Models\Business;
use App\Models\LedgerEntry;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->admin = Admin::factory()->create();
    Sanctum::actingAs($this->admin, ['*'], 'admin');
});

// --- Finding people ------------------------------------------------------

it('lists customers', function () {
    User::factory()->count(3)->create();

    $this->getJson('/api/v1/admin/users')
        ->assertOk()
        ->assertJsonCount(3, 'data')
        ->assertJsonStructure(['data' => [['id', 'name', 'phone', 'available_kobo', 'suspended_at']]]);
});

it('finds a customer by name', function () {
    User::factory()->create(['name' => 'Adaeze Okafor']);
    User::factory()->create(['name' => 'Someone Else']);

    $this->getJson('/api/v1/admin/users?q=Adaeze')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.name', 'Adaeze Okafor');
});

/**
 * Phones are stored E.164. An administrator reading one off a support ticket
 * types the local form, and the search has to meet them there.
 */
it('finds a customer by a locally-typed phone number', function () {
    $user = User::factory()->create(['phone' => '+2348100000123']);
    User::factory()->create(['phone' => '+2348100000999']);

    $this->getJson('/api/v1/admin/users?q=08100000123')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $user->id);
});

it('filters customers by suspension', function () {
    User::factory()->create(['suspended_at' => now(), 'suspension_reason' => 'test']);
    User::factory()->count(2)->create();

    $this->getJson('/api/v1/admin/users?suspended=1')->assertOk()->assertJsonCount(1, 'data');
    $this->getJson('/api/v1/admin/users?suspended=0')->assertOk()->assertJsonCount(2, 'data');
});

it('shows a customer in detail', function () {
    $user = User::factory()->create();

    $this->getJson("/api/v1/admin/users/{$user->id}")
        ->assertOk()
        ->assertJsonPath('data.id', $user->id)
        ->assertJsonStructure(['data' => [
            'available_kobo', 'pending_kobo', 'rewards', 'connections', 'is_reachable',
        ]]);
});

it('lists businesses', function () {
    Business::factory()->count(2)->create();

    $this->getJson('/api/v1/admin/businesses')
        ->assertOk()
        ->assertJsonCount(2, 'data');
});

it('shows a business in detail', function () {
    $business = Business::factory()->create();

    $this->getJson("/api/v1/admin/businesses/{$business->id}")
        ->assertOk()
        ->assertJsonPath('data.id', $business->id)
        ->assertJsonStructure(['data' => ['wallet_kobo', 'held_kobo', 'connections', 'owner']]);
});

// --- Blocking ------------------------------------------------------------

it('suspends a customer and records why', function () {
    $user = User::factory()->create();

    $this->postJson("/api/v1/admin/users/{$user->id}/suspend", ['reason' => 'Fake contacts'])
        ->assertOk();

    $user->refresh();

    expect($user->isSuspended())->toBeTrue()
        ->and($user->suspension_reason)->toBe('Fake contacts');
});

/**
 * The one question every suspension gets asked later is "why".
 */
it('refuses to suspend without a reason', function () {
    $user = User::factory()->create();

    $this->postJson("/api/v1/admin/users/{$user->id}/suspend", [])
        ->assertStatus(422);

    expect($user->fresh()->isSuspended())->toBeFalse();
});

it('signs a suspended customer out', function () {
    $user = User::factory()->create();
    $user->createToken('mobile', ['profile:customer']);

    expect($user->tokens()->count())->toBe(1);

    $this->postJson("/api/v1/admin/users/{$user->id}/suspend", ['reason' => 'Fraud'])->assertOk();

    expect($user->fresh()->tokens()->count())->toBe(0);
});

it('restores a customer', function () {
    $user = User::factory()->create(['suspended_at' => now(), 'suspension_reason' => 'Mistake']);

    $this->deleteJson("/api/v1/admin/users/{$user->id}/suspend")->assertOk();

    $user->refresh();

    expect($user->isSuspended())->toBeFalse()
        ->and($user->suspension_reason)->toBeNull();
});

it('suspends a business', function () {
    $business = Business::factory()->create();

    $this->postJson("/api/v1/admin/businesses/{$business->id}/suspend", ['reason' => 'Spam stories'])
        ->assertOk();

    expect($business->fresh()->isSuspended())->toBeTrue();
});

/**
 * A business profile lives on a user account that also has a customer side.
 * Suspending the merchant must not sign the person out of being a customer.
 */
it('leaves the customer profile signed in when the business is suspended', function () {
    $business = Business::factory()->create();
    $user = $business->user;

    $user->createToken('mobile', ['profile:customer']);
    $user->createToken('mobile', ['profile:business']);

    $this->postJson("/api/v1/admin/businesses/{$business->id}/suspend", ['reason' => 'Spam'])->assertOk();

    $remaining = $user->fresh()->tokens()->get();

    expect($remaining)->toHaveCount(1)
        ->and($remaining->first()->abilities)->toContain('profile:customer');
});

it('restores a business', function () {
    $business = Business::factory()->create(['suspended_at' => now(), 'suspension_reason' => 'x']);

    $this->deleteJson("/api/v1/admin/businesses/{$business->id}/suspend")->assertOk();

    expect($business->fresh()->isSuspended())->toBeFalse();
});

/**
 * Suspension blocks access. It is not a way to take money back — R4 says a
 * cleared reward is never clawed back, and the ledger is append-only.
 */
it('does not touch the ledger when suspending', function () {
    $user = User::factory()->create();
    $before = LedgerEntry::count();

    $this->postJson("/api/v1/admin/users/{$user->id}/suspend", ['reason' => 'Fraud'])->assertOk();

    expect(LedgerEntry::count())->toBe($before);
});

// --- Enforcement ---------------------------------------------------------

it('locks a suspended customer out of the marketplace', function () {
    $user = User::factory()->create();

    $this->postJson("/api/v1/admin/users/{$user->id}/suspend", ['reason' => 'Fraud'])->assertOk();

    $this->app['auth']->forgetGuards();

    $this->withToken($user->fresh()->createToken('mobile', ['profile:customer'])->plainTextToken)
        ->getJson('/api/v1/customer/home')
        ->assertForbidden();
});

it('lets them back in once restored', function () {
    $user = User::factory()->create(['suspended_at' => now(), 'suspension_reason' => 'x']);

    $this->deleteJson("/api/v1/admin/users/{$user->id}/suspend")->assertOk();

    $this->app['auth']->forgetGuards();

    $this->withToken($user->fresh()->createToken('mobile', ['profile:customer'])->plainTextToken)
        ->getJson('/api/v1/customer/home')
        ->assertOk();
});

it('keeps a marketplace token out of these routes', function () {
    $this->app['auth']->forgetGuards();
    $user = User::factory()->create();

    $this->withToken($user->createToken('test')->plainTextToken)
        ->getJson('/api/v1/admin/users')
        ->assertUnauthorized();
});
