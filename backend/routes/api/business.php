<?php

declare(strict_types=1);

use App\Http\Controllers\Api\V1\Business\HomeController;
use App\Http\Controllers\Api\V1\Business\InsightsController;
use App\Http\Controllers\Api\V1\Business\LeadController;
use App\Http\Controllers\Api\V1\Business\ProfileController;
use App\Http\Controllers\Api\V1\Business\StoryController;
use App\Http\Controllers\Api\V1\Business\SyncController;
use App\Http\Controllers\Api\V1\Business\WalletController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Business routes
|--------------------------------------------------------------------------
|
| The paying side. A business token reaches these; a customer token does not.
|
*/

Route::middleware(['auth:sanctum', 'profile:business'])
    ->prefix('business')
    ->group(function (): void {

        // --- Leads ----------------------------------------------------------
        // Search never returns a phone number. It is released at acceptance
        // and nowhere else — see DiscloseContact.
        /*
         * The dashboard, in one call. Four round trips before a merchant sees
         * their balance is several seconds of blank screen on a Nigerian
         * mobile network.
         */
        Route::get('home', HomeController::class);

        Route::get('leads', [LeadController::class, 'index']);

        // Rate limited: doc.md:1928 asks for a visible ceiling rather than a
        // silent failure once a merchant starts working through a list.
        Route::post('leads/sync', [LeadController::class, 'store'])
            ->middleware('throttle:30,1');

        // --- Syncs ----------------------------------------------------------
        Route::get('syncs/requests', [SyncController::class, 'requests']);
        Route::get('syncs/connections', [SyncController::class, 'connections']);

        Route::post('syncs/requests/{syncRequest}/accept', [SyncController::class, 'accept']);
        Route::post('syncs/requests/{syncRequest}/decline', [SyncController::class, 'decline']);

        // Dropping a customer breaks the connection but does NOT forfeit
        // their pending reward. R3.
        Route::post('syncs/connections/{connection}/remove', [SyncController::class, 'remove']);
        Route::post('syncs/connections/{connection}/flag', [SyncController::class, 'flag']);

        // --- Wallet ---------------------------------------------------------
        Route::get('wallet', [WalletController::class, 'show']);
        Route::get('wallet/transactions', [WalletController::class, 'transactions']);
        Route::get('wallet/top-ups', [WalletController::class, 'topUps']);
        Route::post('wallet/top-up', [WalletController::class, 'topUp'])
            ->middleware('throttle:20,1');

        // --- Stories --------------------------------------------------------
        // Video is uploaded straight to Bunny over TUS; only the intent comes
        // from here. Images are proxied — see StoryController.
        /*
         * What actually happened, over a chosen window. Every figure is
         * counted from a table — this screen used to generate its own.
         */
        Route::get('insights', InsightsController::class);

        Route::get('stories', [StoryController::class, 'index']);
        Route::post('stories/upload-intent', [StoryController::class, 'uploadIntent']);
        Route::post('stories/image', [StoryController::class, 'uploadImage']);
        Route::delete('stories/{story}', [StoryController::class, 'destroy']);

        // --- Profile ---------------------------------------------------------
        // The verification tier is NOT here: it is a commercial lever, granted
        // from the admin panel only.
        Route::put('profile', [ProfileController::class, 'update']);
        Route::put('audience', [ProfileController::class, 'updateAudience']);
    });
