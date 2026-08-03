import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

import { COOKIE_NAME } from '@/lib/session';

/**
 * Next 16 renamed Middleware to Proxy. Same file position, same matcher, new
 * name — `middleware.ts` is the deprecated spelling.
 *
 * This does exactly two things, both of them conveniences:
 *
 *  1. Bounces a request with no session cookie to /login, so an unauthenticated
 *     visitor gets the login page instead of a redirect fired from deep inside
 *     a render.
 *  2. Clears the cookie when a page has redirected here with `?expired=1`.
 *     That has to happen here because `cookies().delete()` is illegal during a
 *     server component render, and the API client discovers the expiry
 *     mid-render.
 *
 * It is NOT the authorization boundary. It does not decrypt the cookie, call
 * the API, or look at roles — it runs on every prefetch, and the docs are
 * explicit that security checks belong next to the data. `requireAdmin()` in
 * lib/dal.ts is the real guard, and it runs again on every page and action.
 */
export function proxy(request: NextRequest) {
  const { pathname, searchParams } = request.nextUrl;
  const hasCookie = request.cookies.has(COOKIE_NAME);

  if (pathname === '/login') {
    // Arriving at the login page because something upstream found the session
    // dead. This is the only place that can actually remove the cookie.
    if (searchParams.has('expired')) {
      const response = NextResponse.next();
      response.cookies.delete(COOKIE_NAME);

      return response;
    }

    if (hasCookie) {
      return NextResponse.redirect(new URL('/', request.nextUrl));
    }

    return NextResponse.next();
  }

  if (!hasCookie) {
    const login = new URL('/login', request.nextUrl);

    // So a bookmarked deep link survives signing in.
    if (pathname !== '/') {
      login.searchParams.set('next', pathname);
    }

    return NextResponse.redirect(login);
  }

  return NextResponse.next();
}

export const config = {
  /*
   * Pages only.
   *
   * The trailing `[^.]*` is what keeps static files out: anything with a dot
   * in the last path segment — logo.svg, favicon.ico, a font — is a file in
   * `public/`, and redirecting those to the login page means the logo does not
   * load on the login page itself.
   *
   * `_next/data` is still matched whatever the pattern says, which is fine
   * here because this proxy only reads a cookie and never fetches anything.
   */
  matcher: ['/((?!api/auth|_next/static|_next/image|.*\\.[^.]*$).*)'],
};
