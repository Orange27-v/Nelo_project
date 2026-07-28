<?php

declare(strict_types=1);

use App\Models\Interest;
use Database\Seeders\InterestSeeder;

/**
 * The catalogue the app used to compile in and now fetches.
 *
 * The drift it exists to stop was real: the client shipped 211 entries against
 * the server's 210, and one of them was a duplicate.
 */
it('serves the catalogue without a token', function () {
    Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion', 'position' => 0]);

    // The signup screens need this before anyone has signed in.
    $this->getJson('/api/v1/interests')
        ->assertOk()
        ->assertJsonPath('data.0.slug', 'fashion')
        ->assertJsonPath('data.0.name', 'Fashion');
});

it('sends slugs, which is what the write endpoints take', function () {
    Interest::factory()->create(['slug' => 'food-products', 'name' => 'Food Products']);

    $response = $this->getJson('/api/v1/interests');

    // A name is for display; a slug is the key. Sending only names would leave
    // the client guessing at the key it has to write back.
    expect($response->json('data.0'))->toHaveKeys(['slug', 'name', 'group']);
});

it('keeps the order the pickers render in', function () {
    Interest::factory()->create(['slug' => 'second', 'position' => 5]);
    Interest::factory()->create(['slug' => 'first', 'position' => 1]);

    $this->getJson('/api/v1/interests')
        ->assertJsonPath('data.0.slug', 'first')
        ->assertJsonPath('data.1.slug', 'second');
});

it('groups them, so neither picker has to regroup 210 rows', function () {
    Interest::factory()->create(['slug' => 'shoes', 'group' => 'Retail', 'position' => 0]);
    Interest::factory()->create(['slug' => 'bread', 'group' => 'Food', 'position' => 1]);

    $this->getJson('/api/v1/interests')
        ->assertJsonPath('groups.Retail.0', 'shoes')
        ->assertJsonPath('groups.Food.0', 'bread');
});

it('hides a retired category', function () {
    Interest::factory()->create(['slug' => 'live', 'is_active' => true]);
    Interest::factory()->create(['slug' => 'retired', 'is_active' => false]);

    // Retired rather than deleted: a customer who chose it keeps the row, and
    // the consent boundary they set does not silently change underneath them.
    $this->getJson('/api/v1/interests')
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.slug', 'live');
});

it('carries every category the seeder ships', function () {
    $this->seed(InterestSeeder::class);

    $this->getJson('/api/v1/interests')->assertJsonCount(210, 'data');
});
