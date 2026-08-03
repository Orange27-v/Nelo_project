<?php

declare(strict_types=1);

use App\Http\Controllers\Api\V1\Admin\AccountController;
use App\Http\Controllers\Api\V1\Admin\ActivityController;
use App\Http\Controllers\Api\V1\Admin\AdminAuthController;
use App\Http\Controllers\Api\V1\Admin\AdminController;
use App\Http\Controllers\Api\V1\Admin\AppVersionController;
use App\Http\Controllers\Api\V1\Admin\BannerController;
use App\Http\Controllers\Api\V1\Admin\MetricsController;
use App\Http\Controllers\Api\V1\Admin\PlatformRateController;
use App\Http\Controllers\Api\V1\Admin\StaffController;
use App\Http\Controllers\Api\V1\Admin\ViewRateController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Admin routes
|--------------------------------------------------------------------------
|
| The back office. Guarded by the `admin` Sanctum guard, which authenticates
| against its own provider — a marketplace token cannot reach these no matter
| what abilities it carries.
|
*/

/*
 * Signing in. Outside the guard below, because a request that already has an
 * admin token has no need of this and a request without one could never reach
 * it otherwise.
 *
 * Throttled hard. This is the only endpoint in the system that takes a
 * password, so it is the only one where guessing is a strategy.
 */
Route::prefix('admin/auth')->group(function (): void {
    Route::post('login', [AdminAuthController::class, 'login'])
        ->middleware('throttle:5,1');

    Route::middleware(['auth:admin', 'admin'])->group(function (): void {
        Route::post('logout', [AdminAuthController::class, 'logout']);
        Route::get('me', [AdminAuthController::class, 'me']);
    });
});

Route::middleware(['auth:admin', 'admin'])->prefix('admin')->group(function (): void {

    // Review queue
    Route::get('flags', [AdminController::class, 'flags']);
    Route::post('flags/{flag}/uphold', [AdminController::class, 'upholdFlag']);
    Route::post('flags/{flag}/dismiss', [AdminController::class, 'dismissFlag']);

    // Content moderation
    Route::get('stories/pending', [AdminController::class, 'pendingStories']);
    Route::post('stories/{story}/approve', [AdminController::class, 'approveStory']);
    Route::post('stories/{story}/reject', [AdminController::class, 'rejectStory']);

    // Money — finance role enforced inside the action, not here, so it holds
    // however the endpoint is reached.
    Route::get('payouts/pending', [AdminController::class, 'payouts']);
    Route::post('payouts/{payout}/approve', [AdminController::class, 'approvePayout']);
    Route::post('payouts/{payout}/reject', [AdminController::class, 'rejectPayout']);

    Route::get('reconcile', [AdminController::class, 'reconcile']);

    /*
     * People and merchants.
     *
     * Suspension writes columns that have been enforced since the first
     * migration and written by nothing — see SuspendAccount. It blocks access
     * and never touches the ledger.
     */
    Route::get('users', [AccountController::class, 'users']);
    Route::get('users/{user}', [AccountController::class, 'user']);
    Route::post('users/{user}/suspend', [AccountController::class, 'suspendUser']);
    Route::delete('users/{user}/suspend', [AccountController::class, 'restoreUser']);

    Route::get('businesses', [AccountController::class, 'businesses']);
    Route::get('businesses/{business}', [AccountController::class, 'business']);
    Route::post('businesses/{business}/suspend', [AccountController::class, 'suspendBusiness']);
    Route::delete('businesses/{business}/suspend', [AccountController::class, 'restoreBusiness']);

    // Verification tiers are a commercial lever, so they are admin-only.
    Route::post('businesses/{business}/verification', [AdminController::class, 'setVerification']);

    // The update floor. Raising it stops every install below it, so it sits
    // with the rest of the levers only an owner should be able to pull.
    Route::get('app-version', [AppVersionController::class, 'index']);
    Route::put('app-version/{platform}', [AppVersionController::class, 'update']);

    // What a story view pays. A lever over money that leaves the platform on
    // every view, so it sits with the update floor rather than with content.
    Route::get('view-rates', [ViewRateController::class, 'show']);
    Route::put('view-rates', [ViewRateController::class, 'update']);

    // What a connection costs, and the withdrawal bounds. Owner-only,
    // enforced in the controller: this is the marketplace's economics.
    Route::get('platform-rates', [PlatformRateController::class, 'show']);
    Route::put('platform-rates', [PlatformRateController::class, 'update']);

    // The home-screen carousel. The only surface that puts an image in
    // front of every customer, so it is admin-only and nothing else.
    Route::get('banners', [BannerController::class, 'index']);
    Route::post('banners', [BannerController::class, 'store']);
    Route::post('banners/{banner}', [BannerController::class, 'update']);
    Route::delete('banners/{banner}', [BannerController::class, 'destroy']);

    // The overview screen. Read-only, every role — knowing the size of the
    // payout queue is not a privilege.
    Route::get('metrics', MetricsController::class);

    // Who works here. Owner-only, enforced in the controller so it holds
    // however the endpoint is reached.
    Route::get('admins', [StaffController::class, 'index']);
    Route::post('admins', [StaffController::class, 'store']);
    Route::patch('admins/{staffId}', [StaffController::class, 'updateRole']);
    Route::post('admins/{staffId}/disable', [StaffController::class, 'disable']);
    Route::delete('admins/{staffId}/disable', [StaffController::class, 'enable']);

    // The audit trail. Read-only by construction — there is no route that
    // edits or deletes an entry.
    Route::get('activity', ActivityController::class);

    // NDPA
    Route::get('data-requests', [AdminController::class, 'dataRequests']);
    Route::get('users/{user}/export', [AdminController::class, 'exportUser']);
    Route::delete('users/{user}', [AdminController::class, 'eraseUser']);
});
