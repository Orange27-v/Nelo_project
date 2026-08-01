<?php

declare(strict_types=1);

use App\Http\Controllers\Api\V1\Customer\OnboardingController;
use App\Http\Controllers\Api\V1\Shared\AppVersionController;
use App\Http\Controllers\Api\V1\Shared\AuthController;
use App\Http\Controllers\Api\V1\Shared\BankController;
use App\Http\Controllers\Api\V1\Shared\BannerController;
use App\Http\Controllers\Api\V1\Shared\BusinessProfileController;
use App\Http\Controllers\Api\V1\Shared\InterestController;
use App\Http\Controllers\Api\V1\Shared\MeController;
use App\Http\Controllers\Api\V1\Shared\NotificationController;
use App\Http\Controllers\Api\V1\Shared\ViewRateController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Shared routes
|--------------------------------------------------------------------------
|
| Everything that is not specific to one side of the marketplace: getting in,
| the funnel that runs before a profile exists, and the legal texts.
|
*/

/*
 * The category catalogue. Public and cacheable: it is a list of shop
 * categories, and the signup screens need it before a token exists.
 */
Route::get('interests', [InterestController::class, 'index'])
    ->middleware('throttle:60,1');

/*
 * The oldest build still allowed to run. Public for the same reason the
 * catalogue is: a build that is too old has to be stoppable before anybody
 * signs in, and putting this behind auth risks it being unreachable to the
 * very app it exists to stop. The answer is identical for every device on the
 * platform, so there is nothing in it to protect.
 */
Route::get('app-version', AppVersionController::class)
    ->middleware('throttle:60,1');

/*
 * What a story view pays. Authenticated, because it only renders on signed-in
 * screens, and unlike the sync reward the app cannot ship these as constants —
 * an administrator moves them between releases.
 */
Route::get('view-rates', ViewRateController::class)
    ->middleware(['auth:sanctum', 'throttle:60,1']);

/*
 * The bank list, with the codes a payout recipient needs. Authenticated —
 * it is only reached from the withdrawal screen, and there is no reason to
 * let anonymous traffic drive calls to Paystack on our key.
 */
Route::get('banks', BankController::class)
    ->middleware(['auth:sanctum', 'throttle:30,1']);

/*
 * The home-screen carousel. Authenticated, because it only ever renders on a
 * signed-in dashboard, and an empty list is an ordinary answer rather than an
 * error — the app collapses the slider when nothing comes back.
 */
Route::get('banners', BannerController::class)
    ->middleware(['auth:sanctum', 'throttle:60,1']);

Route::prefix('auth')->group(function (): void {
    /*
     * Throttled twice over. The action counts sends per phone number, which
     * is the control that matters; this one is per IP, and stops a script
     * walking a range of numbers to burn the SMS balance.
     */
    Route::post('otp/request', [AuthController::class, 'requestOtp'])
        ->middleware('throttle:10,1');

    Route::post('otp/verify', [AuthController::class, 'verifyOtp'])
        ->middleware('throttle:20,1');
});

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('session', [AuthController::class, 'session']);
    Route::post('auth/switch-profile', [AuthController::class, 'switchProfile']);
    Route::post('auth/logout', [AuthController::class, 'logout']);
    Route::get('auth/devices', [AuthController::class, 'devices']);
    Route::delete('auth/devices/{token}', [AuthController::class, 'revokeDevice']);

    // Attaching a business profile is done with a CUSTOMER token — the
    // business token cannot exist until the profile does.
    Route::post('business-profile', [BusinessProfileController::class, 'store']);

    /*
     * Device permissions. Account-level, not profile-level: a merchant needs
     * the contacts permission to save a customer's number just as much as a
     * customer needs it to save theirs, and the merchant funnel reaches this
     * step already holding a business token.
     */
    Route::put('me/permissions', [OnboardingController::class, 'permissions']);

    /*
     * The inbox.
     *
     * Shared, because one account holds both profiles — but every read is
     * scoped to the profile the current token was minted for, so a merchant
     * never opens their dashboard to "your reward cleared".
     */
    Route::get('notifications', [NotificationController::class, 'index']);
    Route::get('notifications/unread-count', [NotificationController::class, 'unreadCount']);
    Route::post('notifications/read-all', [NotificationController::class, 'markAllRead']);
    Route::post('notifications/{notification}/read', [NotificationController::class, 'markRead']);

    /*
     * Push registration. Forgetting on sign-out matters as much as
     * registering: without it the next person to use a shared phone receives
     * the last person's notifications.
     */
    Route::post('push-tokens', [NotificationController::class, 'registerToken']);
    Route::delete('push-tokens', [NotificationController::class, 'forgetToken']);

    // NDPA rights, exercised by the data subject themselves rather than only
    // through support: see what is held, and ask to be erased.
    Route::get('me/export', [MeController::class, 'export']);
    Route::delete('me', [MeController::class, 'destroy']);
});
