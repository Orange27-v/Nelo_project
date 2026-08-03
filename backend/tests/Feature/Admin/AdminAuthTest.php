<?php

declare(strict_types=1);

use App\Models\Admin;
use App\Models\User;

/**
 * Signing in to the back office.
 *
 * The behaviour worth protecting here is mostly what the endpoint *refuses* to
 * tell you. A login form that answers "no such account" differently from
 * "wrong password" is an account-enumeration endpoint wearing a hat, and the
 * accounts it enumerates can approve payouts.
 */
beforeEach(function () {
    // AdminFactory sets 'password', and the model casts it to hashed.
    $this->admin = Admin::factory()->owner()->create([
        'email' => 'owner@nelo.test',
    ]);
});

it('issues a token for correct details', function () {
    $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'password',
    ])
        ->assertOk()
        ->assertJsonStructure(['token', 'expires_at', 'admin' => ['id', 'name', 'email', 'role']])
        ->assertJsonPath('admin.role', Admin::OWNER)
        ->assertJsonPath('admin.is_owner', true);
});

it('never returns the password hash', function () {
    $response = $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'password',
    ])->assertOk();

    expect($response->json('admin'))->not->toHaveKey('password');
});

it('records the login', function () {
    expect($this->admin->last_login_at)->toBeNull();

    $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'password',
    ])->assertOk();

    expect($this->admin->fresh()->last_login_at)->not->toBeNull();
});

/**
 * The point of the decoy hash. Both failures must be indistinguishable to
 * anyone holding only the response.
 */
it('answers a wrong password and an unknown email identically', function () {
    $wrongPassword = $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'not-the-password',
    ])->assertStatus(422);

    $unknownEmail = $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'nobody@nelo.test',
        'password' => 'not-the-password',
    ])->assertStatus(422);

    expect($unknownEmail->json())->toEqual($wrongPassword->json());
});

it('refuses a disabled administrator', function () {
    $this->admin->forceFill(['disabled_at' => now()])->save();

    $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'password',
    ])->assertStatus(422);
});

/**
 * `config/sanctum.php` sets `'expiration' => null`, so a token minted without
 * an explicit expiry is permanent. This one releases money.
 */
it('expires the token', function () {
    $response = $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'password',
    ])->assertOk();

    expect($response->json('expires_at'))->not->toBeNull();

    $token = $this->admin->tokens()->sole();

    expect($token->expires_at)->not->toBeNull()
        ->and($token->expires_at->isFuture())->toBeTrue();
});

it('throttles guessing', function () {
    foreach (range(1, 5) as $ignored) {
        $this->postJson('/api/v1/admin/auth/login', [
            'email' => 'owner@nelo.test',
            'password' => 'wrong',
        ])->assertStatus(422);
    }

    $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'wrong',
    ])->assertStatus(429);
});

it('reaches the back office with the issued token', function () {
    $token = $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'password',
    ])->json('token');

    $this->withToken($token)
        ->getJson('/api/v1/admin/flags')
        ->assertOk();
});

it('describes the signed-in administrator', function () {
    $this->withToken($this->admin->createToken('test')->plainTextToken)
        ->getJson('/api/v1/admin/auth/me')
        ->assertOk()
        ->assertJsonPath('data.email', 'owner@nelo.test')
        ->assertJsonPath('data.can_release_money', true);
});

it('revokes the token on logout', function () {
    $token = $this->admin->createToken('test')->plainTextToken;

    $this->withToken($token)
        ->postJson('/api/v1/admin/auth/logout')
        ->assertOk();

    /*
     * Sanctum's guard is a RequestGuard, which memoises the resolved user on
     * the guard instance — and the guard instance outlives a single request
     * inside one test, because the application is not rebooted between calls.
     * Without this the second request is answered from that memo and passes
     * whether or not the token still exists, which is a green test for a
     * revocation that never happened.
     */
    $this->app['auth']->forgetGuards();

    $this->withToken($token)
        ->getJson('/api/v1/admin/flags')
        ->assertUnauthorized();
});

/**
 * The guard separation has to hold on the new routes too — they are the ones
 * that mint the credential, so a marketplace token reaching them would be the
 * worst place to find a gap.
 */
it('refuses a marketplace token on the admin session route', function () {
    $user = User::factory()->create();

    $this->withToken($user->createToken('test')->plainTextToken)
        ->getJson('/api/v1/admin/auth/me')
        ->assertUnauthorized();
});

it('leaves login open to a request with no token at all', function () {
    $this->postJson('/api/v1/admin/auth/login', [
        'email' => 'owner@nelo.test',
        'password' => 'password',
    ])->assertOk();
});
