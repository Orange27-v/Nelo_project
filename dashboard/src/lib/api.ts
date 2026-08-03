import 'server-only';

import { redirect } from 'next/navigation';

import { readSession } from './session';
import type {
  ActivityEntry,
  Admin,
  AppRequirement,
  Banner,
  BusinessDetail,
  BusinessRow,
  DataRequestRow,
  Flag,
  Metrics,
  Paginated,
  PendingPayout,
  PendingStory,
  PlatformRates,
  Reconciliation,
  UserDetail,
  UserRow,
  ViewRates,
} from './types';

/**
 * The only way this app talks to Laravel.
 *
 * Deliberately one exported function per operation rather than a catch-all
 * `/api/admin/[...path]` forwarder. A route that attaches the admin token to
 * whatever path the browser names is a cookie-authenticated open proxy to
 * `POST /admin/payouts/{id}/approve` — it moves the token's bytes out of
 * reach while leaving its authority reachable by any script on this origin.
 * The allow-list below is the point of the whole design.
 *
 * `server-only` at the top makes that structural: importing this from a client
 * component fails the build rather than shipping the base URL to a browser.
 */

/**
 * 127.0.0.1, not localhost.
 *
 * Node 18+ resolves `localhost` to ::1 first and `php artisan serve` binds
 * IPv4 only, so `localhost` produces intermittent ECONNREFUSED from server
 * components — the kind of failure that looks like a flaky network.
 */
const BASE_URL = process.env.ADMIN_API_BASE_URL ?? 'http://127.0.0.1:8000/api/v1';

export class ApiError extends Error {
  constructor(
    readonly status: number,
    message: string,
    readonly body: unknown = null,
  ) {
    super(message);
    this.name = 'ApiError';
  }
}

interface RequestOptions {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  body?: unknown;
  query?: Record<string, string | number | undefined | null>;
  /** Statuses to hand back rather than throw on — `reconcile` answers 409. */
  allow?: number[];
}

async function call<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const session = await readSession();

  if (!session) {
    redirect('/login');
  }

  const url = new URL(BASE_URL + path);

  for (const [key, value] of Object.entries(options.query ?? {})) {
    if (value !== undefined && value !== null && value !== '') {
      url.searchParams.set(key, String(value));
    }
  }

  const response = await fetch(url, {
    method: options.method ?? 'GET',
    headers: {
      Accept: 'application/json',
      'Content-Type': 'application/json',
      Authorization: `Bearer ${session.token}`,
    },
    body: options.body === undefined ? undefined : JSON.stringify(options.body),

    // Never cached. Every one of these is a live operational figure, and Next
    // 16 does not cache fetch by default anyway — stated rather than assumed.
    cache: 'no-store',
  });

  if (response.status === 401) {
    /*
     * The token has expired or been revoked — an administrator disabled
     * mid-session, most likely.
     *
     * The cookie cannot be deleted here: `cookies().delete()` is illegal
     * during a server component render. So the redirect carries a flag and
     * proxy.ts, which *can* mutate response cookies, does the clearing.
     */
    redirect('/login?expired=1');
  }

  const payload = await response.json().catch(() => null);

  if (!response.ok && !(options.allow ?? []).includes(response.status)) {
    throw new ApiError(
      response.status,
      messageFrom(payload) ?? `The back office answered ${response.status}.`,
      payload,
    );
  }

  return payload as T;
}

/** Laravel says `message`, and `errors` for a 422. Prefer the specific one. */
function messageFrom(payload: unknown): string | null {
  if (!payload || typeof payload !== 'object') return null;

  const body = payload as { message?: unknown; errors?: Record<string, string[]> };

  const firstFieldError = body.errors ? Object.values(body.errors)[0]?.[0] : undefined;

  if (typeof firstFieldError === 'string') return firstFieldError;

  return typeof body.message === 'string' ? body.message : null;
}

// --- Session -------------------------------------------------------------

export function me() {
  return call<{ data: Admin }>('/admin/auth/me').then((r) => r.data);
}

export function logoutUpstream() {
  return call<{ ok: boolean }>('/admin/auth/logout', { method: 'POST' });
}

// --- Overview ------------------------------------------------------------

export function metrics(period?: number) {
  return call<{ data: Metrics }>('/admin/metrics', { query: { period } }).then((r) => r.data);
}

/**
 * The books, checked against themselves.
 *
 * 409 is the alarm state, not an error — the endpoint answers it deliberately
 * so a monitor can watch the URL. Allowing it here is what lets the overview
 * render a red banner instead of a crash.
 */
export function reconcile() {
  return call<Reconciliation>('/admin/reconcile', { allow: [409] });
}

// --- People --------------------------------------------------------------

export function users(query: Record<string, string | number | undefined>) {
  return call<Paginated<UserRow>>('/admin/users', { query });
}

export function user(id: number | string) {
  return call<{ data: UserDetail }>(`/admin/users/${id}`).then((r) => r.data);
}

export function suspendUser(id: number | string, reason: string) {
  return call(`/admin/users/${id}/suspend`, { method: 'POST', body: { reason } });
}

export function restoreUser(id: number | string) {
  return call(`/admin/users/${id}/suspend`, { method: 'DELETE' });
}

export function exportUser(id: number | string) {
  return call<Record<string, unknown>>(`/admin/users/${id}/export`);
}

export function eraseUser(id: number | string) {
  return call(`/admin/users/${id}`, { method: 'DELETE' });
}

// --- Businesses ----------------------------------------------------------

export function businesses(query: Record<string, string | number | undefined>) {
  return call<Paginated<BusinessRow>>('/admin/businesses', { query });
}

export function business(id: number | string) {
  return call<{ data: BusinessDetail }>(`/admin/businesses/${id}`).then((r) => r.data);
}

export function suspendBusiness(id: number | string, reason: string) {
  return call(`/admin/businesses/${id}/suspend`, { method: 'POST', body: { reason } });
}

export function restoreBusiness(id: number | string) {
  return call(`/admin/businesses/${id}/suspend`, { method: 'DELETE' });
}

export function setVerification(id: number | string, tier: string) {
  return call(`/admin/businesses/${id}/verification`, { method: 'POST', body: { tier } });
}

// --- Money ---------------------------------------------------------------

export function pendingPayouts() {
  return call<Paginated<PendingPayout>>('/admin/payouts/pending');
}

export function approvePayout(id: number | string) {
  return call(`/admin/payouts/${id}/approve`, { method: 'POST' });
}

export function rejectPayout(id: number | string, reason: string) {
  return call(`/admin/payouts/${id}/reject`, { method: 'POST', body: { reason } });
}

// --- Moderation ----------------------------------------------------------

export function pendingStories() {
  return call<Paginated<PendingStory>>('/admin/stories/pending');
}

export function approveStory(id: number | string) {
  return call(`/admin/stories/${id}/approve`, { method: 'POST' });
}

export function rejectStory(id: number | string, note: string) {
  return call(`/admin/stories/${id}/reject`, { method: 'POST', body: { note } });
}

export function flags() {
  return call<Paginated<Flag>>('/admin/flags');
}

export function upholdFlag(id: number | string, note?: string) {
  return call(`/admin/flags/${id}/uphold`, { method: 'POST', body: { note } });
}

export function dismissFlag(id: number | string, note?: string) {
  return call(`/admin/flags/${id}/dismiss`, { method: 'POST', body: { note } });
}

export function banners() {
  return call<{ data: Banner[] } | Banner[]>('/admin/banners');
}

export function deleteBanner(id: number | string) {
  return call(`/admin/banners/${id}`, { method: 'DELETE' });
}

// --- Rates ---------------------------------------------------------------

export function viewRates() {
  return call<{ data: ViewRates }>('/admin/view-rates').then((r) => r.data);
}

export function updateViewRates(body: Record<string, number | boolean>) {
  return call<{ data: ViewRates }>('/admin/view-rates', { method: 'PUT', body });
}

export function platformRates() {
  return call<{ data: PlatformRates }>('/admin/platform-rates').then((r) => r.data);
}

export function updatePlatformRates(body: Record<string, number>) {
  return call<{ data: PlatformRates }>('/admin/platform-rates', { method: 'PUT', body });
}

export function appVersions() {
  return call<{ data: AppRequirement[] } | AppRequirement[]>('/admin/app-version');
}

export function updateAppVersion(platform: string, body: Record<string, unknown>) {
  return call(`/admin/app-version/${platform}`, { method: 'PUT', body });
}

// --- Compliance ----------------------------------------------------------

export function dataRequests() {
  return call<Paginated<DataRequestRow>>('/admin/data-requests');
}

// --- Staff and audit -----------------------------------------------------

export function admins() {
  return call<{ data: Admin[] }>('/admin/admins').then((r) => r.data);
}

export function createAdmin(body: { name: string; email: string; role: string; password: string }) {
  return call('/admin/admins', { method: 'POST', body });
}

export function setAdminRole(id: number | string, role: string) {
  return call(`/admin/admins/${id}`, { method: 'PATCH', body: { role } });
}

export function disableAdmin(id: number | string) {
  return call(`/admin/admins/${id}/disable`, { method: 'POST' });
}

export function enableAdmin(id: number | string) {
  return call(`/admin/admins/${id}/disable`, { method: 'DELETE' });
}

export function activity(query: Record<string, string | number | undefined>) {
  return call<Paginated<ActivityEntry>>('/admin/activity', { query });
}

// --- Login ---------------------------------------------------------------

/**
 * The one call made without a session, so it does not go through `call()`.
 */
export async function login(email: string, password: string) {
  const response = await fetch(`${BASE_URL}/admin/auth/login`, {
    method: 'POST',
    headers: { Accept: 'application/json', 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password }),
    cache: 'no-store',
  });

  const payload = await response.json().catch(() => null);

  if (!response.ok) {
    throw new ApiError(
      response.status,
      response.status === 429
        ? 'Too many attempts. Wait a minute and try again.'
        : (messageFrom(payload) ?? 'Those details do not match an administrator.'),
      payload,
    );
  }

  return payload as { token: string; expires_at: string; admin: Admin };
}
