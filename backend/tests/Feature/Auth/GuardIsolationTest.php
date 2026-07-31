<?php

declare(strict_types=1);

use App\Models\Admin;
use App\Models\User;

/**
 * A token issued for one side of the product cannot be used on the other.
 *
 * These deliberately send a **real bearer token** rather than using
 * Sanctum::actingAs(). That helper sets the resolved user directly and never
 * runs the guard, which is why it hid two faults for as long as it did:
 *
 *  - the `admin` guard named a provider (`admins`) that was never defined, so
 *    config('auth.providers.admins.model') was null and every genuine admin
 *    token died on `$tokenable instanceof null`. The back office could not be
 *    used with a token at all.
 *
 *  - the `sanctum` guard had no provider, and Sanctum's hasValidProvider()
 *    returns true whenever the provider is null. Every `auth:sanctum` route
 *    therefore accepted an administrator's token. Nothing was actually served
 *    — the profile middleware called a method only User has and threw — but
 *    that was the call order saving it, not a check.
 *
 * Both are configuration, which is exactly the kind of thing that breaks
 * quietly and is never noticed until it matters.
 */
it('refuses an administrator token on a marketplace route', function () {
    $admin = Admin::factory()->create(['role' => Admin::OWNER]);

    $this->withToken($admin->createToken('test')->plainTextToken)
        ->getJson('/api/v1/customer/home')
        ->assertUnauthorized();
});

it('refuses a marketplace token on an administrator route', function () {
    $user = User::factory()->create();

    $this->withToken($user->createToken('test')->plainTextToken)
        ->getJson('/api/v1/admin/app-version')
        ->assertUnauthorized();
});

it('lets a real administrator token through', function () {
    $admin = Admin::factory()->create(['role' => Admin::OWNER]);

    // The `admins` provider has to exist for this to be anything but a 500.
    $this->withToken($admin->createToken('test')->plainTextToken)
        ->getJson('/api/v1/admin/app-version')
        ->assertOk();
});

it('lets a real marketplace token through', function () {
    $user = User::factory()->create();

    $this->withToken($user->createToken('test')->plainTextToken)
        ->getJson('/api/v1/notifications')
        ->assertOk();
});
