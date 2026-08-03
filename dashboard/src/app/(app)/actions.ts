'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';

import * as api from '@/lib/api';
import { requireAdmin, requireFinance, requireOwner } from '@/lib/dal';
import { clearSession } from '@/lib/session';

/**
 * Every mutation the dashboard can make.
 *
 * Each one calls a guard first. That is not belt-and-braces on top of the
 * proxy — the proxy genuinely cannot cover these. A server action is a POST to
 * whatever route it is used on, so a matcher that skips a path skips its
 * actions too, and Next's own docs say to "always verify authentication and
 * authorization inside each Server Function rather than relying on Proxy
 * alone".
 *
 * The role guards mirror what Laravel enforces inside the domain actions. The
 * server is what makes them true; these stop the UI from offering an action
 * that is going to come back 403.
 */

/** What every mutation here answers with. */
export interface ActionResult {
  error?: string;
  saved?: boolean;
}

export async function logout() {
  await requireAdmin();

  // Revoke upstream first, so the token dies even if the cookie somehow
  // survives. A failure here must not strand the person in a signed-in shell.
  await api.logoutUpstream().catch(() => undefined);

  await clearSession();

  redirect('/login');
}

// --- People --------------------------------------------------------------

export async function suspendUser(id: number, formData: FormData): Promise<ActionResult> {
  await requireAdmin();

  const reason = String(formData.get('reason') ?? '').trim();

  if (!reason) return { error: 'Give a reason. It is recorded against the account.' };

  await api.suspendUser(id, reason);
  revalidatePath(`/users/${id}`);
  revalidatePath('/users');

  return {};
}

export async function restoreUser(id: number): Promise<ActionResult> {
  await requireAdmin();
  await api.restoreUser(id);
  revalidatePath(`/users/${id}`);
  revalidatePath('/users');

  return {};
}

export async function suspendBusiness(id: number, formData: FormData): Promise<ActionResult> {
  await requireAdmin();

  const reason = String(formData.get('reason') ?? '').trim();

  if (!reason) return { error: 'Give a reason. It is recorded against the business.' };

  await api.suspendBusiness(id, reason);
  revalidatePath(`/businesses/${id}`);
  revalidatePath('/businesses');

  return {};
}

export async function restoreBusiness(id: number): Promise<ActionResult> {
  await requireAdmin();
  await api.restoreBusiness(id);
  revalidatePath(`/businesses/${id}`);
  revalidatePath('/businesses');

  return {};
}

export async function setVerification(id: number, tier: string): Promise<ActionResult> {
  await requireAdmin();
  await api.setVerification(id, tier);
  revalidatePath(`/businesses/${id}`);

  return {};
}

/**
 * Erasure. Anonymises rather than deletes — the only way to honour it
 * alongside the financial records the ledger must keep.
 */
export async function eraseUser(id: number): Promise<ActionResult> {
  await requireOwner();
  await api.eraseUser(id);
  revalidatePath(`/users/${id}`);

  return {};
}

// --- Money ---------------------------------------------------------------

export async function approvePayout(id: number): Promise<ActionResult> {
  await requireFinance();
  await api.approvePayout(id);
  revalidatePath('/payouts');

  return {};
}

export async function rejectPayout(id: number, formData: FormData): Promise<ActionResult> {
  await requireFinance();

  const reason = String(formData.get('reason') ?? '').trim();

  if (!reason) return { error: 'Say why. The customer is told, and the money goes back.' };

  await api.rejectPayout(id, reason);
  revalidatePath('/payouts');

  return {};
}

// --- Moderation ----------------------------------------------------------

export async function approveStory(id: number): Promise<ActionResult> {
  await requireAdmin();
  await api.approveStory(id);
  revalidatePath('/stories');

  return {};
}

export async function rejectStory(id: number, formData: FormData): Promise<ActionResult> {
  await requireAdmin();

  const note = String(formData.get('note') ?? '').trim();

  if (!note) return { error: 'A note is required. The business is shown it.' };

  await api.rejectStory(id, note);
  revalidatePath('/stories');

  return {};
}

/**
 * Upholding takes an optional note rather than a FormData, because it is
 * reached from a plain button with no form behind it.
 */
export async function upholdFlag(id: number, note?: string): Promise<ActionResult> {
  await requireAdmin();
  await api.upholdFlag(id, note?.trim() || undefined);
  revalidatePath('/flags');

  return {};
}

export async function dismissFlag(id: number, formData: FormData): Promise<ActionResult> {
  await requireAdmin();
  await api.dismissFlag(id, String(formData.get('note') ?? '').trim() || undefined);
  revalidatePath('/flags');

  return {};
}

// --- Rates ---------------------------------------------------------------

export async function updateViewRates(_previous: ActionResult, formData: FormData): Promise<ActionResult> {
  await requireOwner();

  const numbers = [
    'reward_kobo',
    'platform_fee_kobo',
    'qualify_percent',
    'qualify_floor_seconds',
    'qualify_ceiling_seconds',
    'daily_reward_cap_kobo',
    'clearance_days',
  ];

  const body: Record<string, number | boolean> = {
    is_active: formData.get('is_active') === 'on',
  };

  for (const field of numbers) {
    body[field] = Number(formData.get(field) ?? 0);
  }

  try {
    await api.updateViewRates(body);
  } catch (error) {
    return { error: error instanceof api.ApiError ? error.message : 'Could not save.' };
  }

  revalidatePath('/rates');

  return { saved: true };
}

export async function updatePlatformRates(_previous: ActionResult, formData: FormData): Promise<ActionResult> {
  await requireOwner();

  const fields = [
    'sync_price_kobo',
    'reward_kobo',
    'platform_fee_kobo',
    'clearance_days',
    'withdrawal_min_kobo',
    'withdrawal_max_kobo',
    'withdrawal_daily_max_kobo',
    'auto_approve_below_kobo',
  ];

  const body: Record<string, number> = {};

  for (const field of fields) {
    body[field] = Number(formData.get(field) ?? 0);
  }

  try {
    await api.updatePlatformRates(body);
  } catch (error) {
    return { error: error instanceof api.ApiError ? error.message : 'Could not save.' };
  }

  revalidatePath('/rates');

  return { saved: true };
}

// --- Staff ---------------------------------------------------------------

export async function createAdmin(_previous: ActionResult, formData: FormData): Promise<ActionResult> {
  await requireOwner();

  try {
    await api.createAdmin({
      name: String(formData.get('name') ?? '').trim(),
      email: String(formData.get('email') ?? '').trim(),
      role: String(formData.get('role') ?? 'support'),
      password: String(formData.get('password') ?? ''),
    });
  } catch (error) {
    return { error: error instanceof api.ApiError ? error.message : 'Could not create.' };
  }

  revalidatePath('/admins');

  return { saved: true };
}

export async function setAdminRole(id: number, role: string): Promise<ActionResult> {
  await requireOwner();
  await api.setAdminRole(id, role);
  revalidatePath('/admins');

  return {};
}

export async function disableAdmin(id: number): Promise<ActionResult> {
  await requireOwner();
  await api.disableAdmin(id);
  revalidatePath('/admins');

  return {};
}

export async function enableAdmin(id: number): Promise<ActionResult> {
  await requireOwner();
  await api.enableAdmin(id);
  revalidatePath('/admins');

  return {};
}
