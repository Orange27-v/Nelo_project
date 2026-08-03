import 'server-only';

import { cache } from 'react';
import { redirect } from 'next/navigation';

import { readSession, type Session } from './session';
import type { AdminRole } from './types';

/**
 * The guard.
 *
 * Next's own guidance is blunt about why this exists rather than living in
 * proxy.ts: Proxy "should not be used as a full session management or
 * authorization solution" and "should not be your only line of defense… The
 * majority of security checks should be performed as close as possible to your
 * data source."
 *
 * It also runs on prefetches, and — the part that actually bites — server
 * actions are POSTs to the route they sit on, so a matcher that skips a path
 * skips the actions on it too. Every page and every action calls this itself.
 *
 * `cache()` memoises for the duration of one render pass, so a layout and five
 * components asking "who is this?" costs one cookie read rather than six.
 */
export const requireAdmin = cache(async (): Promise<Session> => {
  const session = await readSession();

  if (!session) {
    redirect('/login');
  }

  return session;
});

/**
 * Roles, checked here as well as on the server that matters.
 *
 * Laravel enforces these inside the domain actions — `canReleaseMoney()` in
 * ApprovePayout, `isOwner()` for erasure and rates — so this is not what makes
 * them true. It is what stops the interface offering an action it knows will
 * be refused, which is a different job and worth doing separately.
 */
export async function requireFinance(): Promise<Session> {
  const session = await requireAdmin();

  if (session.role !== 'finance' && session.role !== 'owner') {
    redirect('/?denied=finance');
  }

  return session;
}

export async function requireOwner(): Promise<Session> {
  const session = await requireAdmin();

  if (session.role !== 'owner') {
    redirect('/?denied=owner');
  }

  return session;
}

export function canReleaseMoney(role: AdminRole): boolean {
  return role === 'finance' || role === 'owner';
}

export function isOwner(role: AdminRole): boolean {
  return role === 'owner';
}
