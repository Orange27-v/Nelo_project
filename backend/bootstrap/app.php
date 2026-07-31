<?php

declare(strict_types=1);

use App\Http\Middleware\EnsureActiveProfile;
use App\Http\Middleware\EnsureAdmin;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
        then: function (): void {
            // One version prefix, split by audience rather than by resource.
            // A customer token and a business token reach different route
            // files, so a mistake in one cannot widen access in the other.
            Route::middleware('api')->prefix('api/v1')->group(function (): void {
                require base_path('routes/api/shared.php');
                require base_path('routes/api/customer.php');
                require base_path('routes/api/business.php');
                require base_path('routes/api/admin.php');
            });

            // Outside the version prefix and outside auth: these are called by
            // Paystack and Bunny, which authenticate by signature.
            Route::middleware('api')
                ->prefix('webhooks')
                ->group(base_path('routes/api/webhooks.php'));
        },
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'profile' => EnsureActiveProfile::class,
            'admin' => EnsureAdmin::class,
        ]);

        // There is no login page to send anybody to — the only web route is the
        // landing page. Without this, an unauthenticated request that omits
        // `Accept: application/json` makes Laravel look up a `login` route,
        // which throws, so a probe of a protected URL answers 500 and writes a
        // stack trace to the log instead of simply saying 401.
        $middleware->redirectGuestsTo(fn (): ?string => null);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->is('webhooks/*'),
        );
    })->create();
