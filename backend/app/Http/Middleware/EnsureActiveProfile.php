<?php

declare(strict_types=1);

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Gate a route to one side of the marketplace.
 *
 * One account can hold both profiles, so the route files cannot be trusted to
 * separate them on their own: the check is on the *token's* ability, which is
 * fixed when the token is issued. Switching profile mints a new token rather
 * than widening the one in hand, so a customer token can never reach a
 * business endpoint even on the same account.
 */
final class EnsureActiveProfile
{
    public function handle(Request $request, Closure $next, string $profile): Response
    {
        /** @var User|null $user */
        $user = $request->user();

        if ($user === null) {
            abort(401);
        }

        // Ability first: it is the cheapest check and the one that does not
        // depend on anything having been loaded off the account.
        if (! $user->tokenCan("profile:{$profile}")) {
            abort(403, 'This session is not using that profile.');
        }

        if ($user->isSuspended()) {
            abort(403, 'This account is suspended.');
        }

        if ($profile === User::PROFILE_BUSINESS && ! $user->hasBusinessProfile()) {
            abort(403, 'This account has no business profile.');
        }

        return $next($request);
    }
}
