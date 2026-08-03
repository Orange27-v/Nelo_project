<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\OpenReward;
use App\Models\Admin;
use App\Models\Business;
use App\Models\Connection;
use App\Models\PlatformRate;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

/** A valid, exhaustive set of terms, for tests that only vary one field. */
function terms(array $overrides = []): array
{
    return array_merge([
        'sync_price_kobo' => 5_000,
        'reward_kobo' => 3_500,
        'platform_fee_kobo' => 1_500,
        'clearance_days' => 5,
        'withdrawal_min_kobo' => 50_000,
        'withdrawal_max_kobo' => 3_000_000,
        'withdrawal_daily_max_kobo' => 6_000_000,
        'auto_approve_below_kobo' => 1_000_000,
    ], $overrides);
}

it('shows the terms in force', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->getJson('/api/v1/admin/platform-rates')
        ->assertOk()
        ->assertJsonPath('data.sync_price_kobo', 3_600)
        ->assertJsonPath('data.reward_kobo', 2_500)
        ->assertJsonPath('data.platform_fee_kobo', 1_100);
});

it('lets an owner change the sync price', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->putJson('/api/v1/admin/platform-rates', terms())
        ->assertOk()
        ->assertJsonPath('data.sync_price_kobo', 5_000);

    expect(PlatformRate::current()->syncPrice()->kobo)->toBe(5_000);
});

it('keeps support and finance away from the sync price', function () {
    Sanctum::actingAs(Admin::factory()->create(), ['*'], 'admin');
    $this->putJson('/api/v1/admin/platform-rates', terms())->assertForbidden();

    $this->app['auth']->forgetGuards();

    Sanctum::actingAs(Admin::factory()->finance()->create(), ['*'], 'admin');
    $this->putJson('/api/v1/admin/platform-rates', terms())->assertForbidden();
});

/**
 * "A gap here is money that exists on one side of the ledger and not the
 * other" — config/nelo.php. The defaults were reviewed by a human; anything an
 * administrator types is not.
 */
it('refuses a split that does not add up', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->putJson('/api/v1/admin/platform-rates', terms([
        'sync_price_kobo' => 5_000,
        'reward_kobo' => 3_500,
        'platform_fee_kobo' => 1_000, // ₦45 of a ₦50 price
    ]))->assertStatus(422);

    expect(PlatformRate::current()->syncPrice()->kobo)->toBe(3_600);
});

it('refuses a minimum withdrawal above the maximum', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->putJson('/api/v1/admin/platform-rates', terms([
        'withdrawal_min_kobo' => 4_000_000,
    ]))->assertStatus(422);
});

it('refuses a single withdrawal larger than the daily limit', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');

    $this->putJson('/api/v1/admin/platform-rates', terms([
        'withdrawal_max_kobo' => 9_000_000,
    ]))->assertStatus(422);
});

it('records who changed the terms', function () {
    $owner = Admin::factory()->owner()->create();
    Sanctum::actingAs($owner, ['*'], 'admin');

    $this->putJson('/api/v1/admin/platform-rates', terms())->assertOk();

    $this->getJson('/api/v1/admin/activity?log_name=platform_rates.updated')
        ->assertOk()
        ->assertJsonPath('data.0.causer.id', $owner->id);
});

/**
 * The guarantee that makes an editable price safe at all. OpenReward snapshots
 * the price onto the reward, so a change prices the next connection and never
 * revalues one that already exists — R4, and the same property FundCampaign
 * gives a funded campaign.
 */
it('does not revalue a reward that already exists', function () {
    $business = Business::factory()->create();
    $user = User::factory()->create();

    // Fund the merchant so the hold can be placed.
    app(PostTransaction::class)(
        type: 'seed',
        legs: [
            Leg::debit(app(Wallet::class)->settlement(), naira('1000')),
            Leg::credit(app(Wallet::class)->forBusiness($business), naira('1000')),
        ],
        idempotencyKey: 'seed-rate-test',
    );

    $connection = Connection::create([
        'business_id' => $business->id,
        'user_id' => $user->id,
        'status' => Connection::ACTIVE,
        'synced_at' => now(),
    ]);

    $reward = app(OpenReward::class)($connection);

    expect($reward->sync_price_kobo)->toBe(3_600)
        ->and($reward->amount_kobo)->toBe(2_500);

    // The price moves afterwards.
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');
    $this->putJson('/api/v1/admin/platform-rates', terms())->assertOk();

    expect($reward->fresh()->sync_price_kobo)->toBe(3_600)
        ->and($reward->fresh()->amount_kobo)->toBe(2_500);
});

it('prices the next connection at the new rate', function () {
    Sanctum::actingAs(Admin::factory()->owner()->create(), ['*'], 'admin');
    $this->putJson('/api/v1/admin/platform-rates', terms())->assertOk();

    $business = Business::factory()->create();
    $user = User::factory()->create();

    app(PostTransaction::class)(
        type: 'seed',
        legs: [
            Leg::debit(app(Wallet::class)->settlement(), naira('1000')),
            Leg::credit(app(Wallet::class)->forBusiness($business), naira('1000')),
        ],
        idempotencyKey: 'seed-rate-test-2',
    );

    $connection = Connection::create([
        'business_id' => $business->id,
        'user_id' => $user->id,
        'status' => Connection::ACTIVE,
        'synced_at' => now(),
    ]);

    $reward = app(OpenReward::class)($connection);

    expect($reward->sync_price_kobo)->toBe(5_000)
        ->and($reward->amount_kobo)->toBe(3_500);
});
