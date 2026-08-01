/**
 * Single source of truth for the site's factual claims.
 *
 * The reward mechanic mirrors `nelo/lib/config/constants.dart` and the rules in
 * `reference/relationship_rules.md`. That file is explicit: "If a rule and the
 * copy ever disagree, the rule wins and the copy is wrong." Keep these in step
 * with the app, and never state a figure on the site that isn't derived here.
 */

/** `kSyncRewardAmount` — reward for one connection that holds. */
export const REWARD_AMOUNT = 25;

/** `kEarningsClearanceDays` — days a connection must survive to clear. */
export const CLEARANCE_DAYS = 5;

/** What a business pays per connection: the customer reward plus the platform fee. */
export const BUSINESS_PLATFORM_FEE = 11;
export const BUSINESS_COST_PER_CONNECTION = REWARD_AMOUNT + BUSINESS_PLATFORM_FEE; // ₦36

export const SITE_URL = 'https://nelomarketplace.com';

/** Format a naira amount with thousands separators. */
export function naira(amount: number): string {
  return `₦${amount.toLocaleString('en-NG')}`;
}

export interface NavLink {
  label: string;
  href: string;
}

export interface NavItem {
  label: string;
  /** A plain link, or a group that opens as a dropdown. Never both. */
  href?: string;
  children?: readonly NavLink[];
}

/** The two audiences sit together under one dropdown. */
export const AUDIENCE_LINKS: readonly NavLink[] = [
  { label: 'For users', href: '/#for-users' },
  { label: 'For businesses', href: '/#for-businesses' },
] as const;

export const NAV_ITEMS: readonly NavItem[] = [
  { label: "Who it's for", children: AUDIENCE_LINKS },
  { label: 'The reward rule', href: '/#reward-rule' },
  { label: 'Trust', href: '/#trust' },
] as const;

/** Flattened, for the footer — a footer column wants no dropdowns. */
export const NAV_LINKS: readonly NavLink[] = NAV_ITEMS.flatMap((item) =>
  item.children ? [...item.children] : item.href ? [{ label: item.label, href: item.href }] : [],
);

export const LEGAL_LINKS = [
  { label: 'Privacy Policy', href: '/privacy' },
  { label: 'Terms & Conditions', href: '/terms' },
] as const;

/**
 * Availability. Nelo has no published store listing yet, and there is no Apple
 * Developer account, so iOS has no date attached to it. When a listing goes
 * live, set the `url` — every CTA on the site reads from here.
 */
export interface PlatformAvailability {
  id: 'android' | 'ios';
  name: string;
  status: string;
  detail: string;
  requirement: string;
  url: string | null;
}

export const PLATFORMS: readonly PlatformAvailability[] = [
  {
    id: 'android',
    name: 'Android',
    status: 'Coming to Google Play',
    detail: 'The Android build is in testing. It will be published to Google Play first.',
    requirement: 'Android 8.0 or later',
    url: null,
  },
  {
    id: 'ios',
    name: 'iPhone',
    status: 'Not yet available',
    detail: 'The iOS build follows Android. We will announce a date once it is confirmed.',
    requirement: 'iOS 15.0 or later',
    url: null,
  },
] as const;

/** True once any platform has a real store link to point at. */
export const IS_LAUNCHED = PLATFORMS.some((platform) => platform.url !== null);
