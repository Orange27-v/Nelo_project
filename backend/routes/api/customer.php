<?php

declare(strict_types=1);

use App\Http\Controllers\Api\V1\Customer\DiscoverController;
use App\Http\Controllers\Api\V1\Customer\HomeController;
use App\Http\Controllers\Api\V1\Customer\OnboardingController;
use App\Http\Controllers\Api\V1\Customer\ProfileController;
use App\Http\Controllers\Api\V1\Customer\StoryFeedController;
use App\Http\Controllers\Api\V1\Customer\SyncController;
use App\Http\Controllers\Api\V1\Customer\WalletController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Customer routes
|--------------------------------------------------------------------------
|
| The earning side. Every route here requires a token minted for the customer
| profile — see EnsureActiveProfile — so a business session cannot reach them
| even though both profiles hang off one account.
|
*/

Route::middleware(['auth:sanctum', 'profile:customer'])
    ->prefix('customer')
    ->group(function (): void {

        // --- Signup funnel -------------------------------------------------
        // Each step is idempotent and separately addressable, so an abandoned
        // signup resumes where it stopped rather than starting again.
        Route::put('location', [OnboardingController::class, 'location']);
        Route::put('interests', [OnboardingController::class, 'interests']);
        Route::put('profile', [OnboardingController::class, 'profile']);
        Route::post('consent', [OnboardingController::class, 'consent']);

        /*
         * Reach controls. Not part of the funnel — reachable for the life of
         * the account, because withdrawing consent must never be harder than
         * giving it.
         */
        Route::put('settings', [OnboardingController::class, 'settings']);

        // --- Home -----------------------------------------------------------
        // One call rather than four round trips before anything renders.
        Route::get('home', HomeController::class);

        /*
         * The profile screen. Activity totals are money arithmetic and belong
         * on the server; the consent record and disclosure count are what a
         * person is entitled to see about who holds their number.
         */
        Route::get('profile', ProfileController::class);

        // --- Discover ------------------------------------------------------
        // Only businesses in the categories this customer chose.
        Route::get('discover', [DiscoverController::class, 'index']);

        // --- Syncs ----------------------------------------------------------
        Route::get('syncs/requests', [SyncController::class, 'requests']);
        Route::get('syncs/connections', [SyncController::class, 'connections']);
        Route::post('syncs', [SyncController::class, 'store']);

        Route::post('syncs/requests/{syncRequest}/accept', [SyncController::class, 'accept']);
        Route::post('syncs/requests/{syncRequest}/decline', [SyncController::class, 'decline']);

        // R6 — the preview is where the confirmation gets the amount it names,
        // so the warning and the consequence cannot disagree.
        Route::get('syncs/connections/{connection}/unsync-preview', [SyncController::class, 'unsyncPreview']);
        Route::post('syncs/connections/{connection}/unsync', [SyncController::class, 'unsync']);
        Route::post('syncs/connections/{connection}/flag', [SyncController::class, 'flag']);

        // --- Wallet ---------------------------------------------------------
        Route::get('wallet', [WalletController::class, 'show']);
        Route::get('wallet/pending', [WalletController::class, 'pending']);
        Route::get('wallet/transactions', [WalletController::class, 'transactions']);
        Route::get('wallet/bank-accounts', [WalletController::class, 'bankAccounts']);
        Route::post('wallet/bank-accounts', [WalletController::class, 'addBankAccount']);
        Route::get('wallet/payouts', [WalletController::class, 'payouts']);

        // Throttled hard: this is the one endpoint that sends money out.
        Route::post('wallet/withdraw', [WalletController::class, 'withdraw'])
            ->middleware('throttle:6,1');

        // --- Stories --------------------------------------------------------
        // Media URLs are signed per request and expire with the story, so a
        // link kept from a story that has ended is worthless.
        Route::get('stories', [StoryFeedController::class, 'index']);
        Route::get('stories/{story}', [StoryFeedController::class, 'show']);
        /*
         * Watch progress, sent every few seconds while a story plays. Throttled
         * well above the heartbeat rate: this is the endpoint that decides who
         * gets paid, so a client hammering it should be stopped, but an honest
         * one watching several long videos must not be.
         */
        Route::post('stories/{story}/watch', [StoryFeedController::class, 'watch'])
            ->middleware('throttle:120,1');

        Route::post('stories/{story}/claim', [StoryFeedController::class, 'claim'])
            ->middleware('throttle:30,1');

        Route::post('stories/{story}/react', [StoryFeedController::class, 'react']);
        Route::post('stories/{story}/share', [StoryFeedController::class, 'share']);
    });
