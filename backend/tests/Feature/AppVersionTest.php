<?php

declare(strict_types=1);

use App\Models\Admin;
use App\Models\AppRequirement;
use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Laravel\Sanctum\Sanctum;

/**
 * The update floor.
 *
 * Raising it stops every install below it, and the people who would tell you
 * that was a mistake are behind the same gate. The rules worth holding are
 * that an untouched host blocks nobody, that the floor is readable without a
 * token, and that the link the app is told to send people to can only be a
 * store.
 */
beforeEach(function () {
    Cache::flush();
});

it('blocks nobody until somebody raises the floor', function () {
    // Shipping the migration must change nothing. A host where an
    // administrator has never touched this answers zero.
    $this->getJson('/api/v1/app-version?platform=android')
        ->assertOk()
        ->assertJsonPath('min_build', 0);
});

it('survives being served from a cache that serialises', function () {
    AppRequirement::create(['platform' => 'android', 'min_build' => 7]);

    // The default array driver keeps objects in memory and never serialises,
    // which is precisely why it cannot catch this: caching an Eloquent model
    // and reading it back from a file store yields __PHP_Incomplete_Class, and
    // the next property access fatals. It only showed up on the device.
    config(['cache.default' => 'file']);
    Cache::flush();

    $this->getJson('/api/v1/app-version?platform=android')
        ->assertOk()
        ->assertJsonPath('min_build', 7);

    // The second call is the one that reads from the cache.
    $this->getJson('/api/v1/app-version?platform=android')
        ->assertOk()
        ->assertJsonPath('min_build', 7);

    Cache::flush();
});

it('shows nothing while the switch is off, without losing the floor', function () {
    $requirement = AppRequirement::create([
        'platform' => 'android',
        'min_build' => 12,
        'latest_build' => 20,
        'is_active' => false,
    ]);

    Sanctum::actingAs(User::factory()->create());

    // Nothing blocked, nothing suggested.
    $this->getJson('/api/v1/app-version?platform=android')
        ->assertOk()
        ->assertJsonPath('min_build', 0)
        ->assertJsonPath('latest_build', null);

    // But the numbers are still on the row, so switching it back on does not
    // mean remembering what they were.
    expect($requirement->fresh()->min_build)->toBe(12);
});

it('puts the same floor back when the switch is turned on', function () {
    AppRequirement::create([
        'platform' => 'android',
        'min_build' => 12,
        'is_active' => false,
    ]);

    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $this->putJson('/api/v1/admin/app-version/android', [
        'min_build' => 12,
        'is_active' => true,
    ])->assertOk();

    $this->getJson('/api/v1/app-version?platform=android')
        ->assertJsonPath('min_build', 12);
});

it('is readable without a token', function () {
    AppRequirement::create(['platform' => 'android', 'min_build' => 7]);

    // A build too old to be trusted has to be stoppable at the door, before
    // anybody signs in.
    $this->getJson('/api/v1/app-version?platform=android')
        ->assertOk()
        ->assertJsonPath('min_build', 7);
});

it('answers per platform', function () {
    AppRequirement::create(['platform' => 'android', 'min_build' => 9]);
    AppRequirement::create(['platform' => 'ios', 'min_build' => 3]);

    $this->getJson('/api/v1/app-version?platform=ios')
        ->assertJsonPath('min_build', 3);
});

it('refuses a platform there is no app for', function () {
    // Rather than a 500 from a lookup that was never going to match.
    $this->getJson('/api/v1/app-version?platform=windows')
        ->assertStatus(422);

    $this->getJson('/api/v1/app-version')->assertStatus(422);
});

it('carries a null store link rather than inventing one', function () {
    // There is no Apple Developer account yet, so iOS has nowhere to send
    // anybody. The app draws the message without a button.
    AppRequirement::create([
        'platform' => 'ios',
        'min_build' => 4,
        'store_url' => null,
    ]);

    $this->getJson('/api/v1/app-version?platform=ios')
        ->assertOk()
        ->assertJsonPath('store_url', null);
});

it('cannot be published with a customer token', function () {
    Sanctum::actingAs(User::factory()->create());

    $this->putJson('/api/v1/admin/app-version/android', ['min_build' => 99])
        ->assertUnauthorized();

    expect(AppRequirement::count())->toBe(0);
});

it('publishes a floor and takes effect immediately', function () {
    // Warm the public cache with the old answer first.
    $this->getJson('/api/v1/app-version?platform=android')
        ->assertJsonPath('min_build', 0);

    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $this->putJson('/api/v1/admin/app-version/android', [
        'min_build' => 12,
        'store_url' => 'https://play.google.com/store/apps/details?id=ng.nelo.app',
    ])->assertOk();

    // A minute-long cache would make the lever useless when it is most needed,
    // so publishing forgets it.
    $this->getJson('/api/v1/app-version?platform=android')
        ->assertJsonPath('min_build', 12);
});

it('only accepts a link to a real store', function (string $url) {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    // This URL becomes a button on a screen nobody can dismiss. Left open, a
    // compromised admin account could funnel every customer somewhere of its
    // choosing with no way back.
    $this->putJson('/api/v1/admin/app-version/android', [
        'min_build' => 5,
        'store_url' => $url,
    ])->assertStatus(422);

    expect(AppRequirement::count())->toBe(0);
})->with([
    'https://nelo-update.example.com/app.apk',
    'http://play.google.com/store/apps/details?id=ng.nelo.app',
    'javascript:alert(1)',
    'https://play.google.com.evil.test/store',
]);

it('accepts the two places an app can come from', function (string $url) {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $this->putJson('/api/v1/admin/app-version/android', [
        'min_build' => 5,
        'store_url' => $url,
    ])->assertOk();
})->with([
    'https://play.google.com/store/apps/details?id=ng.nelo.app',
    'https://apps.apple.com/ng/app/nelo/id123456789',
    'market://details?id=ng.nelo.app',
]);

it('refuses a nudge older than the block', function () {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    // Otherwise somebody is asked to update to a build they are already
    // blocked for.
    $this->putJson('/api/v1/admin/app-version/android', [
        'min_build' => 20,
        'latest_build' => 10,
    ])->assertStatus(422);
});

it('refuses a platform there is no app for when publishing', function () {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $this->putJson('/api/v1/admin/app-version/windows', ['min_build' => 1])
        ->assertNotFound();
});

it('lists both platforms even before either is configured', function () {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $this->getJson('/api/v1/admin/app-version')
        ->assertOk()
        ->assertJsonCount(2, 'data')
        ->assertJsonPath('data.0.min_build', 0);
});
