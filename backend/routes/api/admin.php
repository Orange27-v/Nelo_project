<?php

declare(strict_types=1);

use App\Http\Controllers\Api\V1\Admin\AdminController;
use App\Http\Controllers\Api\V1\Admin\AppVersionController;
use App\Http\Controllers\Api\V1\Admin\BannerController;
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

    // The home-screen carousel. The only surface that puts an image in
    // front of every customer, so it is admin-only and nothing else.
    Route::get('banners', [BannerController::class, 'index']);
    Route::post('banners', [BannerController::class, 'store']);
    Route::post('banners/{banner}', [BannerController::class, 'update']);
    Route::delete('banners/{banner}', [BannerController::class, 'destroy']);

    // NDPA
    Route::get('data-requests', [AdminController::class, 'dataRequests']);
    Route::get('users/{user}/export', [AdminController::class, 'exportUser']);
    Route::delete('users/{user}', [AdminController::class, 'eraseUser']);
});
