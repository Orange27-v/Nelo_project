<?php

declare(strict_types=1);

use App\Models\Admin;
use App\Models\Banner;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;

/**
 * The home-screen carousel.
 *
 * These slides used to be three JPEGs compiled into the app, so changing a
 * promotion meant a release and a store review. The rules worth holding are
 * that a customer only ever sees what is live, that the app is handed
 * something it can actually fetch, and that the upload cannot be talked into
 * writing a file that is not an image.
 */
beforeEach(function () {
    Storage::fake('public');
});

it('serves only what is live', function () {
    Banner::create([
        'title' => 'Running',
        'image_path' => 'banners/live.jpg',
        'position' => 0,
    ]);

    Banner::create([
        'title' => 'Switched off',
        'image_path' => 'banners/off.jpg',
        'is_active' => false,
    ]);

    Banner::create([
        'title' => 'Not started',
        'image_path' => 'banners/later.jpg',
        'starts_at' => now()->addWeek(),
    ]);

    Banner::create([
        'title' => 'Finished',
        'image_path' => 'banners/over.jpg',
        'ends_at' => now()->subDay(),
    ]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/v1/banners')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.title', 'Running');
});

it('treats an open-ended window as running', function () {
    // Most promotions have no end date — they run until somebody stops them.
    // A missing date has to count as inside the window, not outside it.
    Banner::create([
        'title' => 'Open ended',
        'image_path' => 'banners/open.jpg',
        'starts_at' => now()->subDay(),
        'ends_at' => null,
    ]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/v1/banners')->assertJsonCount(1, 'data');
});

it('answers an empty list rather than an error when nothing is running', function () {
    Sanctum::actingAs(User::factory()->create());

    // The app collapses the carousel on this. It is an ordinary state for a
    // host with no promotion, not a failure.
    $this->getJson('/api/v1/banners')
        ->assertOk()
        ->assertJsonPath('data', []);
});

it('sends a path the device can join onto its own host', function () {
    Banner::create(['title' => 'One', 'image_path' => 'banners/one.jpg']);

    Sanctum::actingAs(User::factory()->create());

    $path = $this->getJson('/api/v1/banners')->json('data.0.image_path');

    // Not an absolute URL: the server does not know the host the handset
    // reached it on — 10.0.2.2 from an emulator, a LAN address from a phone —
    // so a URL built here would point somewhere the device cannot get to.
    expect($path)->toStartWith('/')
        ->and($path)->not->toStartWith('http');
});

it('keeps the order the carousel renders in', function () {
    Banner::create(['title' => 'Second', 'image_path' => 'b/2.jpg', 'position' => 5]);
    Banner::create(['title' => 'First', 'image_path' => 'b/1.jpg', 'position' => 1]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/v1/banners')
        ->assertJsonPath('data.0.title', 'First')
        ->assertJsonPath('data.1.title', 'Second');
});

it('is not readable without a token', function () {
    $this->getJson('/api/v1/banners')->assertUnauthorized();
});

it('cannot be managed with a customer token', function () {
    Sanctum::actingAs(User::factory()->create());

    // This is the one surface that puts an image in front of every customer.
    $this->postJson('/api/v1/admin/banners', ['title' => 'Mine'])
        ->assertUnauthorized();
});

it('stores an uploaded image and serves it', function () {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $response = $this->post('/api/v1/admin/banners', [
        'title' => 'Launch week',
        'image' => UploadedFile::fake()->image('promo.jpg', 1200, 600),
    ]);

    $response->assertCreated();

    $banner = Banner::sole();

    expect($banner->title)->toBe('Launch week');
    Storage::disk('public')->assertExists($banner->image_path);

    // Under a generated name in the banners directory — the caller does not
    // get to choose where their file lands.
    expect($banner->image_path)->toStartWith(Banner::DIRECTORY.'/')
        ->and($banner->image_path)->not->toContain('promo.jpg');
});

it('refuses a file that is not an image', function () {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $this->post('/api/v1/admin/banners', [
        'title' => 'Not a banner',
        'image' => UploadedFile::fake()->create('payload.php', 8, 'text/x-php'),
    ])->assertStatus(422);

    expect(Banner::count())->toBe(0);
    expect(Storage::disk('public')->allFiles())->toBeEmpty();
});

it('removes the artwork when the row goes', function () {
    Sanctum::actingAs(Admin::factory()->create(['role' => Admin::OWNER]), guard: 'admin');

    $this->post('/api/v1/admin/banners', [
        'title' => 'Temporary',
        'image' => UploadedFile::fake()->image('promo.jpg'),
    ])->assertCreated();

    $banner = Banner::sole();
    $path = $banner->image_path;

    $this->deleteJson("/api/v1/admin/banners/{$banner->id}")->assertNoContent();

    // An unreferenced file nobody can reach is still somebody's data sitting
    // on a disk.
    Storage::disk('public')->assertMissing($path);
});
