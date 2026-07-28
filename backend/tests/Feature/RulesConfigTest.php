<?php

declare(strict_types=1);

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
