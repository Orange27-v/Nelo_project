<?php

declare(strict_types=1);

use App\Models\PlatformRate;
use App\Models\ViewRate;

/**
 * The marketplace rules have to agree with each other and with the client.
 *
 * These are cheap assertions against config, and they exist because every one
 * of them has a way of going wrong silently: a split that does not add up
 * leaves money stranded on one side of the ledger, and a clearance window
 * that disagrees with the app means the wallet screen counts down to the
 * wrong day.
 */
it('splits the sync price exhaustively', function () {
    $price = kobo(config('nelo.sync_price_kobo'));
    $reward = kobo(config('nelo.reward_kobo'));
    $fee = kobo(config('nelo.platform_fee_kobo'));

    expect($reward->plus($fee))->toEqualMoney($price);
});

it('charges the business more than it pays the customer', function () {
    expect(config('nelo.sync_price_kobo'))
        ->toBeGreaterThan(config('nelo.reward_kobo'));
});

it('agrees with the constants the app ships', function () {
    $constants = file_get_contents(
        __DIR__.'/../../../nelo/lib/config/constants.dart'
    );

    // kSyncRewardAmount = 25, kEarningsClearanceDays = 5, and the withdrawal
    // bounds. Naira on the client, kobo here.
    expect($constants)->toMatch('/kSyncRewardAmount = '.intdiv(config('nelo.reward_kobo'), 100).'/')
        ->and($constants)->toMatch('/kEarningsClearanceDays = '.config('nelo.clearance_days').'/')
        ->and($constants)->toMatch('/kMinWithdrawal = '.intdiv(config('nelo.withdrawal.min_kobo'), 100).'/')
        ->and($constants)->toMatch('/kMaxWithdrawal = '.intdiv(config('nelo.withdrawal.max_kobo'), 100).'/');
})->skip(
    ! file_exists(__DIR__.'/../../../nelo/lib/config/constants.dart'),
    'the Flutter app is not checked out beside the backend'
);

/*
 * The sync price now lives in a table an administrator can edit, but
 * config/nelo.php is still where its defaults are stated and still what the
 * assertions above check. PlatformRate::DEFAULTS restates those numbers, so
 * the two have to be held together — otherwise a fresh host starts on one set
 * of terms and the config file documents another.
 */
it('defaults the platform rates to what the config file says', function () {
    expect(PlatformRate::DEFAULTS['sync_price_kobo'])->toBe(config('nelo.sync_price_kobo'))
        ->and(PlatformRate::DEFAULTS['reward_kobo'])->toBe(config('nelo.reward_kobo'))
        ->and(PlatformRate::DEFAULTS['platform_fee_kobo'])->toBe(config('nelo.platform_fee_kobo'))
        ->and(PlatformRate::DEFAULTS['clearance_days'])->toBe(config('nelo.clearance_days'))
        ->and(PlatformRate::DEFAULTS['withdrawal_min_kobo'])->toBe(config('nelo.withdrawal.min_kobo'))
        ->and(PlatformRate::DEFAULTS['withdrawal_max_kobo'])->toBe(config('nelo.withdrawal.max_kobo'))
        ->and(PlatformRate::DEFAULTS['withdrawal_daily_max_kobo'])->toBe(config('nelo.withdrawal.daily_max_kobo'))
        ->and(PlatformRate::DEFAULTS['auto_approve_below_kobo'])->toBe(config('nelo.withdrawal.auto_approve_below_kobo'));
});

it('splits the sync price exhaustively on an unconfigured host', function () {
    $rate = PlatformRate::current();

    expect($rate->exists)->toBeFalse()
        ->and($rate->splitIsExhaustive())->toBeTrue()
        ->and($rate->syncPrice()->kobo)->toBe(3_600);
});

it('matches the platform rate column defaults it duplicates', function () {
    $migrated = PlatformRate::create([]);

    foreach (PlatformRate::DEFAULTS as $key => $value) {
        expect($migrated->fresh()->{$key})->toEqual($value);
    }
});

/*
 * The view rate splits for the same reason the sync price does. It is a
 * separate assertion because the numbers live in the database rather than in
 * config — an administrator can move them between deploys, so the invariant has
 * to be a property of the model rather than of a config file somebody reviewed.
 */
it('splits the view charge exhaustively', function () {
    $rate = new ViewRate([
        'reward_kobo' => 100,
        'platform_fee_kobo' => 50,
    ]);

    expect($rate->charge()->kobo)
        ->toBe($rate->reward()->kobo + $rate->platformFee()->kobo)
        ->toBe(150);
});

it('answers sensibly before an administrator has set anything', function () {
    // A column default only applies to an INSERT. Without explicit defaults on
    // the unsaved model every one of these is null, and charge() is a 500 on
    // every story upload on a host nobody has configured.
    $rate = ViewRate::current();

    expect($rate->exists)->toBeFalse()
        ->and($rate->is_active)->toBeFalse()
        ->and($rate->charge()->kobo)->toBe(300)
        ->and($rate->qualifyingSeconds(5_400))->toBe(300);
});

it('matches the column defaults it duplicates', function () {
    // The model spells out defaults the migration also declares. They have to
    // agree, or a fresh host and a migrated one behave differently.
    $migrated = ViewRate::create([]);

    foreach (ViewRate::DEFAULTS as $key => $value) {
        expect($migrated->fresh()->{$key})->toEqual($value);
    }
});

it('asks for five minutes of a ninety-minute video, and less of a short one', function () {
    $rate = new ViewRate([
        'qualify_percent' => 50,
        'qualify_floor_seconds' => 3,
        'qualify_ceiling_seconds' => 300,
    ]);

    // Half the running time, until that would be more than anybody will sit
    // through for one reward — then it stops rising.
    expect($rate->qualifyingSeconds(6))->toBe(3)        // floor, not 3s of 6s
        ->and($rate->qualifyingSeconds(30))->toBe(15)
        ->and($rate->qualifyingSeconds(60))->toBe(30)
        ->and($rate->qualifyingSeconds(600))->toBe(300) // ceiling starts biting
        ->and($rate->qualifyingSeconds(5_400))->toBe(300); // 90 minutes → 5 min
});

it('never asks for more watching than a story has', function () {
    // A ceiling above the running time would make a short story unqualifiable,
    // which is a rate an administrator can enter and would never see fail.
    $rate = new ViewRate([
        'qualify_percent' => 100,
        'qualify_floor_seconds' => 3,
        'qualify_ceiling_seconds' => 300,
    ]);

    expect($rate->qualifyingSeconds(5))->toBeLessThanOrEqual(5);
});

it('keeps a story alive for at least as long as the free tier promises', function () {
    expect(config('nelo.stories.lifetimes.pro'))
        ->toBeGreaterThanOrEqual(config('nelo.stories.lifetimes.free'));
});

it('never signs a media URL for longer than the shortest story lives', function () {
    // A signature outliving the story it points at is a story that never
    // really expired.
    expect(config('nelo.stories.signed_url_ttl'))
        ->toBeLessThanOrEqual(config('nelo.stories.lifetimes.free'));
});
