<?php

declare(strict_types=1);

use App\Models\Business;
use App\Models\Interest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->merchant = User::factory()->create();
    $this->business = Business::factory()->create([
        'user_id' => $this->merchant->id,
        'name' => 'Emeka Fashions',
    ]);

    Sanctum::actingAs($this->merchant, ['profile:business']);
});

it('lets a merchant edit their own details', function () {
    $this->putJson('/api/v1/business/profile', [
        'name' => 'Emeka Fashions Ltd',
        'category' => 'Fashion & Apparel',
        'tagline' => 'Lagos tailoring since 2011',
        'working_hours' => ['mon' => '09:00-18:00'],
    ])->assertOk();

    $business = $this->business->fresh();

    expect($business->name)->toBe('Emeka Fashions Ltd')
        ->and($business->tagline)->toBe('Lagos tailoring since 2011')
        ->and($business->working_hours)->toBe(['mon' => '09:00-18:00']);
});

it('will not let a merchant verify themselves', function () {
    $this->putJson('/api/v1/business/profile', [
        'name' => 'Emeka Fashions',
        'verification_tier' => Business::TIER_GOLD,
        'verified_at' => now()->toIso8601String(),
    ])->assertOk();

    // Verification raises visibility in Discover and in the story feed, so a
    // merchant who could grant it would rank themselves to the top for free.
    expect($this->business->fresh()->isVerified())->toBeFalse()
        ->and($this->business->fresh()->verification_tier)->toBe(Business::TIER_NONE);
});

it('refuses a customer token', function () {
    Sanctum::actingAs(User::factory()->create(), ['profile:customer']);

    $this->putJson('/api/v1/business/profile', ['name' => 'Not Mine'])
        ->assertForbidden();
});

describe('audience', function () {
    beforeEach(function () {
        $this->fashion = Interest::factory()->create(['slug' => 'fashion']);
        $this->food = Interest::factory()->create(['slug' => 'food']);
    });

    it('replaces the set rather than adding to it', function () {
        $this->putJson('/api/v1/business/audience', [
            'audience' => ['fashion', 'food'],
        ])->assertOk();

        expect($this->business->fresh()->targetInterests)->toHaveCount(2);

        // Dropping one has to actually narrow the reach, not just fail to
        // widen it.
        $this->putJson('/api/v1/business/audience', ['audience' => ['food']])
            ->assertOk();

        expect($this->business->fresh()->targetInterests->pluck('slug')->all())
            ->toBe(['food']);
    });

    it('allows an empty audience, which reaches nobody', function () {
        $this->putJson('/api/v1/business/audience', ['audience' => ['fashion']]);

        // A legitimate thing to want while you pause spending.
        $this->putJson('/api/v1/business/audience', ['audience' => []])
            ->assertOk();

        expect($this->business->fresh()->targetInterests)->toBeEmpty();
    });

    it('refuses a category that does not exist', function () {
        $this->putJson('/api/v1/business/audience', [
            'audience' => ['not-a-category'],
        ])->assertStatus(422);
    });

    it('ignores a retired category', function () {
        Interest::factory()->create(['slug' => 'retired', 'is_active' => false]);

        $this->putJson('/api/v1/business/audience', [
            'audience' => ['fashion', 'retired'],
        ])->assertOk();

        expect($this->business->fresh()->targetInterests->pluck('slug')->all())
            ->toBe(['fashion']);
    });
});
