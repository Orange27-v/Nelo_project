<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use App\Models\Admin;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/**
 * Admin routes take the admin guard and nothing else.
 *
 * A marketplace token cannot satisfy this: it authenticates against a
 * different provider entirely, so there is no shared column to get wrong.
 *
 * The Admin is also bound into the container here, so controller actions can
 * type-hint `Admin $admin` and get a real, checked type. Reaching for
 * `$request->user()` instead returns whatever the default guard's model is —
 * which is `User`, and which no static analysis can tell you is wrong until
 * something calls `isOwner()` on it in production.
 */
final class EnsureAdmin
{
    public function handle(Request $request, Closure $next): Response
    {
        $admin = Auth::guard('admin')->user();

        if (! $admin instanceof Admin) {
            abort(401);
        }

        if ($admin->isDisabled()) {
            abort(403, 'This administrator account is disabled.');
        }

        app()->instance(Admin::class, $admin);

        return $next($request);
    }
}
