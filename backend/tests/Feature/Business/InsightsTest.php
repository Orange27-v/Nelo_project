<?php

declare(strict_types=1);

use App\Models\Business;
use App\Models\Connection;
use App\Models\Interest;
use App\Models\Story;
use App\Models\SyncRequest;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->merchant = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchant->id]);

    Sanctum::actingAs($this->merchant, ['profile:business']);

    $this->syncedAt = function (DateTimeInterface $when, array $attributes = []) {
        return Connection::factory()->create([
            'business_id' => $this->business->id,
            'user_id' => User::factory()->create($attributes)->id,
            'status' => Connection::ACTIVE,
            'synced_at' => $when,
        ]);
    };
});

it('counts only what happened inside the window', function () {
    ($this->syncedAt)(now()->subDays(3));
    ($this->syncedAt)(now()->subDays(20));
    ($this->syncedAt)(now()->subDays(60));

    $week = $this->getJson('/api/v1/business/insights?period=7')->json('overview');
    $month = $this->getJson('/api/v1/business/insights?period=30')->json('overview');

    expect($week['syncs'])->toBe(1)
        ->and($month['syncs'])->toBe(2);
});

it('falls back to thirty days rather than trusting an arbitrary window', function () {
    ($this->syncedAt)(now()->subDays(20));

    // A caller asking for 3650 days must not be able to define the report.
    expect($this->getJson('/api/v1/business/insights?period=3650')->json('period_days'))
        ->toBe(30);
});

it('reports reach as people, not impressions', function () {
    $story = Story::factory()->create(['business_id' => $this->business->id]);
    $viewer = User::factory()->create();

    DB::table('story_views')->insert([
        'story_id' => $story->id,
        'user_id' => $viewer->id,
        'viewed_at' => now()->subDay(),
    ]);

    // The unique constraint on (story, user) is the point: a merchant paying
    // for reach needs to know how many people saw it, not how many times a
    // scroll bounced.
    expect($this->getJson('/api/v1/business/insights?period=7')->json('overview.reach'))
        ->toBe(1);
});

it('shows no delta at all when there is nothing to compare against', function () {
    ($this->syncedAt)(now()->subDays(2));

    // Zero to five is not "+500%", it is a first week. An arrow implies a
    // trend somebody could act on.
    expect($this->getJson('/api/v1/business/insights?period=7')->json('overview.syncs_delta'))
        ->toBeNull();
});

it('compares against the window before, not against a fixed month', function () {
    ($this->syncedAt)(now()->subDays(2));
    ($this->syncedAt)(now()->subDays(3));
    ($this->syncedAt)(now()->subDays(9));

    // Two this week against one last week. Compared loosely because JSON
    // renders 1.0 as 1 — which is also why the client parses this as a `num`
    // rather than casting straight to double.
    expect($this->getJson('/api/v1/business/insights?period=7')->json('overview.syncs_delta'))
        ->toEqual(1);
});

it('credits a story only for syncs that actually came from it', function () {
    $fromStory = Story::factory()->create(['business_id' => $this->business->id]);
    $other = Story::factory()->create(['business_id' => $this->business->id]);

    SyncRequest::factory()->create([
        'business_id' => $this->business->id,
        'user_id' => User::factory()->create()->id,
        'initiator' => SyncRequest::FROM_CUSTOMER,
        'source_type' => $fromStory->getMorphClass(),
        'source_id' => $fromStory->id,
    ]);

    $stories = collect(
        $this->getJson('/api/v1/business/insights?period=30')->json('stories')
    )->keyBy('id');

    // A story nobody synced from shows zero rather than a share of the total.
    expect($stories[$fromStory->id]['syncs'])->toBe(1)
        ->and($stories[$other->id]['syncs'])->toBe(0);
});

it('returns empty breakdowns rather than plausible ones', function () {
    $response = $this->getJson('/api/v1/business/insights?period=30')->assertOk();

    // A merchant who has done nothing should see that they have done nothing.
    expect($response->json('stories'))->toBe([])
        ->and($response->json('syncs_by_location'))->toBe([])
        ->and($response->json('overview.acceptance_rate'))->toBeNull();
});

it('groups syncs by the customer\'s city and chosen categories', function () {
    $interest = Interest::factory()->create(['name' => 'Fashion']);

    $connection = ($this->syncedAt)(now()->subDay(), ['lga' => 'Ikeja']);
    $connection->user->interests()->sync([$interest->id]);

    $response = $this->getJson('/api/v1/business/insights?period=7')->assertOk();

    expect($response->json('syncs_by_location.0'))
        ->toBe(['label' => 'Ikeja', 'value' => 1])
        ->and($response->json('syncs_by_interest.0'))
        ->toBe(['label' => 'Fashion', 'value' => 1]);
});

it('never names an individual customer in a breakdown', function () {
    ($this->syncedAt)(now()->subDay(), [
        'name' => 'Chinedu Okeke',
        'phone' => '+2348031234567',
        'lga' => 'Ikeja',
    ]);

    $body = $this->getJson('/api/v1/business/insights?period=7')->getContent();

    // Insights are the shape of who syncs, not a list of who they are.
    expect($body)->not->toContain('Chinedu Okeke')
        ->and($body)->not->toContain('+2348031234567');
});

it('is closed to a customer token', function () {
    Sanctum::actingAs(User::factory()->create(), ['profile:customer']);

    $this->getJson('/api/v1/business/insights')->assertForbidden();
});
