import 'server-only';

import { cookies } from 'next/headers';
import { EncryptJWT, jwtDecrypt } from 'jose';

import type { AdminRole } from './types';

/**
 * Where the admin token lives.
 *
 * Not localStorage, and not a readable cookie. This token approves payouts and
 * reads every customer's phone number; anything a script on this origin can
 * read, an injected script can exfiltrate.
 *
 * The cookie holds an encrypted JWT rather than the Sanctum token itself. That
 * buys two things: a stolen cookie jar is not directly a bearer credential
 * against the Laravel API, and the role travels with it so the sidebar can be
 * rendered without a round trip. The role in here is advisory — every action
 * is still refused server-side by the Laravel action if it should be.
 */

export const COOKIE_NAME = 'nelo_admin_session';

export interface Session {
  /** The Sanctum personal access token. Never leaves the server. */
  token: string;
  adminId: number;
  role: AdminRole;
}

/**
 * Read at call time rather than at module load.
 *
 * A module-level `process.env.SESSION_SECRET!` is evaluated when the bundle is
 * first imported, which on a misconfigured host means a confusing crash during
 * an unrelated render instead of a clear one here.
 */
function key(): Uint8Array {
  const secret = process.env.SESSION_SECRET;

  if (!secret || secret.length < 32) {
    throw new Error(
      'SESSION_SECRET must be set to at least 32 characters. It encrypts the ' +
        'admin session cookie; without it the back office cannot hold a session.',
    );
  }

  return new TextEncoder().encode(secret.slice(0, 32));
}

export async function seal(session: Session, expiresAt: Date): Promise<string> {
  return new EncryptJWT({ ...session })
    .setProtectedHeader({ alg: 'dir', enc: 'A256GCM' })
    .setIssuedAt()
    .setExpirationTime(expiresAt)
    .encrypt(key());
}

/** Null for anything that is not a currently valid session — expired, tampered, or absent. */
export async function unseal(value: string | undefined): Promise<Session | null> {
  if (!value) return null;

  try {
    const { payload } = await jwtDecrypt(value, key());

    return {
      token: payload.token as string,
      adminId: payload.adminId as number,
      role: payload.role as AdminRole,
    };
  } catch {
    // A cookie we cannot decrypt is a cookie from a previous SESSION_SECRET,
    // an expired one, or a forged one. All three mean "not signed in".
    return null;
  }
}

export async function readSession(): Promise<Session | null> {
  // `cookies()` is async in Next 16 — synchronous access was removed, not
  // deprecated.
  return unseal((await cookies()).get(COOKIE_NAME)?.value);
}

export async function writeSession(session: Session, expiresAt: Date): Promise<void> {
  (await cookies()).set(COOKIE_NAME, await seal(session, expiresAt), {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',

    /*
     * Strict, not lax. The back office is never legitimately entered from
     * another site, so the cost — a link from email or Slack lands on the
     * login page the first time — is worth paying on a console that releases
     * money.
     */
    sameSite: 'strict',
    path: '/',
    expires: expiresAt,
  });
}

export async function clearSession(): Promise<void> {
  (await cookies()).delete(COOKIE_NAME);
}
