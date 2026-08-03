'use server';

import { redirect } from 'next/navigation';

import { ApiError, login as loginUpstream } from '@/lib/api';
import { writeSession } from '@/lib/session';

export interface LoginState {
  error?: string;
}

/**
 * Signing in.
 *
 * A server action rather than a route handler on purpose. Both can set
 * cookies, but an action gets Next's Origin/Host CSRF check for free and does
 * not publish a plain JSON endpoint for a credential-stuffing script to point
 * at. The Laravel side is throttled at 5/minute regardless.
 */
export async function login(_previous: LoginState, formData: FormData): Promise<LoginState> {
  const email = String(formData.get('email') ?? '').trim();
  const password = String(formData.get('password') ?? '');
  const next = String(formData.get('next') ?? '');

  if (!email || !password) {
    return { error: 'Enter your email and password.' };
  }

  let session;

  try {
    session = await loginUpstream(email, password);
  } catch (error) {
    if (error instanceof ApiError) {
      // Whatever Laravel said, which is the same sentence for a wrong password
      // and an unknown address — deliberately, so this form cannot be used to
      // find out who works here.
      return { error: error.message };
    }

    return {
      error:
        'Could not reach the back office. Check that the API is running and ' +
        'that ADMIN_API_BASE_URL points at it.',
    };
  }

  const expiresAt = new Date(session.expires_at);

  await writeSession(
    {
      token: session.token,
      adminId: session.admin.id,
      role: session.admin.role,
    },
    expiresAt,
  );

  /*
   * Outside the try/catch — redirect() works by throwing, so catching around
   * it would swallow the navigation and look like a silent failure.
   *
   * `next` is checked for a leading slash and no second slash: an open
   * redirect on a login form is how a phishing page gets to wear your domain.
   */
  redirect(next.startsWith('/') && !next.startsWith('//') ? next : '/');
}
