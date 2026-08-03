/**
 * The shapes the Laravel back office actually returns.
 *
 * Hand-written rather than generated. Every amount crosses the wire as an
 * integer number of kobo — `Money::jsonSerialize()` returns kobo and nothing
 * else — so every field that holds money is named `*_kobo` and is a number.
 * There is no `amount: string` anywhere, and there must never be a float.
 */

export type AdminRole = 'support' | 'finance' | 'owner';

export interface Admin {
  id: number;
  name: string;
  email: string;
  role: AdminRole;
  can_release_money: boolean;
  is_owner: boolean;
  last_login_at: string | null;
  disabled_at?: string | null;
  created_at?: string | null;
}

/** Laravel's paginator, as it comes off `->paginate()`. */
export interface Paginated<T> {
  data: T[];
  current_page: number;
  last_page: number;
  per_page: number;
  total: number;
  from: number | null;
  to: number | null;
}

export interface UserRow {
  id: number;
  name: string | null;
  phone: string;
  state: string | null;
  lga: string | null;
  available_kobo: number;
  has_business: boolean;
  suspended_at: string | null;
  created_at: string | null;
}

export interface RewardTotals {
  count: number;
  total_kobo: number;
}

export interface PayoutRow {
  id: number;
  amount_kobo: number;
  status: string;
  requested_at: string | null;
  failure_reason?: string | null;
}

export interface UserDetail {
  id: number;
  name: string | null;
  phone: string;
  gender: string | null;
  state: string | null;
  lga: string | null;
  bio: string | null;
  interests: string[];

  allow_syncing: boolean;
  pause_earnings: boolean;
  contact_permission: boolean;
  phone_verified_at: string | null;
  /** All of the above, combined — why a customer is or is not discoverable. */
  is_reachable: boolean;

  suspended_at: string | null;
  suspension_reason: string | null;
  anonymised_at: string | null;

  available_kobo: number;
  /** Derived from the rewards, never stored — R8. */
  pending_kobo: number;
  rewards: Record<'pending' | 'cleared' | 'forfeited', RewardTotals>;

  connections: { active: number; broken: number };
  business: {
    id: number;
    name: string;
    verification_tier: string;
    suspended_at: string | null;
  } | null;
  payouts: PayoutRow[];

  last_active_at: string | null;
  created_at: string | null;
}

export type VerificationTier = 'none' | 'verified' | 'gold' | 'pro' | 'enterprise';

export interface BusinessRow {
  id: number;
  name: string;
  category: string | null;
  state: string | null;
  verification_tier: VerificationTier;
  active_connections: number;
  suspended_at: string | null;
  created_at: string | null;
}

export interface StoryRow {
  id: number;
  kind: 'video' | 'image';
  caption: string | null;
  status: string;
  moderation_status: 'pending' | 'approved' | 'rejected';
  view_count: number;
  published_at: string | null;
}

export interface BusinessDetail {
  id: number;
  name: string;
  category: string | null;
  tagline: string | null;
  email: string | null;
  phone: string | null;
  state: string | null;
  lga: string | null;
  verification_tier: VerificationTier;
  verified_at: string | null;
  allow_business_sync: boolean;
  target_interests: string[];

  suspended_at: string | null;
  suspension_reason: string | null;

  owner: { id: number; name: string | null; phone: string };

  wallet_kobo: number;
  /** Reserved against pending rewards — not theirs to spend. */
  held_kobo: number;

  connections: { active: number; broken: number };
  spent_kobo: number;
  stories: StoryRow[];
  created_at: string | null;
}

export interface Delta {
  current: number;
  previous: number;
  /** Null when the previous window was empty — growth from nothing is not a
   *  percentage, and rendering it as one flatters an empty week. */
  delta: number | null;
}

/**
 * One row per day across the window, empty days included — the API fills them
 * so a chart cannot draw a straight line across a quiet week.
 */
export interface SeriesPoint {
  date: string;
  signups: number;
  connections: number;
  cleared_kobo: number;
}

export interface Metrics {
  period_days: number;
  series: SeriesPoint[];
  money: {
    platform_revenue_kobo: number;
    customer_balances_kobo: number;
    merchant_wallets_kobo: number;
    held_kobo: number;
    settlement_kobo: number;
  };
  growth: {
    signups: Delta;
    businesses: Delta;
    connections: Delta;
    connections_broken: Delta;
    total_users: number;
    total_businesses: number;
    suspended_users: number;
    suspended_businesses: number;
  };
  rewards: {
    sync: Record<'pending' | 'cleared' | 'forfeited', RewardTotals>;
    story_views: Record<'pending' | 'cleared' | 'forfeited', RewardTotals>;
  };
  stories: {
    published: number;
    views: number;
    qualified_views: number;
    campaign_spend_kobo: number;
  };
  queues: {
    pending_payouts: number;
    pending_stories: number;
    open_flags: number;
    pending_data_requests: number;
    pending_top_ups: number;
  };
}

/** `GET admin/reconcile` answers 409 when the books do not balance. */
export interface Reconciliation {
  sound: boolean;
  summary: string;
  accounts_checked: number;
  total_kobo: number;
  drifted: unknown[];
}

export interface ViewRates {
  is_active: boolean;
  reward_kobo: number;
  platform_fee_kobo: number;
  /** Always reward + fee. Derived server-side, never a stored column. */
  charge_kobo: number;
  qualify_percent: number;
  qualify_floor_seconds: number;
  qualify_ceiling_seconds: number;
  daily_reward_cap_kobo: number;
  clearance_days: number;
  /** Seconds of watching required, by story length. */
  examples: Record<string, number>;
}

export interface PlatformRates {
  sync_price_kobo: number;
  reward_kobo: number;
  platform_fee_kobo: number;
  clearance_days: number;
  withdrawal_min_kobo: number;
  withdrawal_max_kobo: number;
  withdrawal_daily_max_kobo: number;
  auto_approve_below_kobo: number;
  clearance_days_is_a_term: boolean;
  published_in: string[];
}

export interface PendingPayout {
  id: number;
  amount_kobo: number;
  status: string;
  requested_at: string | null;
  user: { id: number; name: string | null; phone: string };
  bank_account: {
    account_name: string;
    account_number: string;
    bank_name: string;
  } | null;
}

export interface PendingStory {
  id: number;
  kind: 'video' | 'image';
  caption: string | null;
  duration_seconds: number | null;
  created_at: string | null;
  business: { id: number; name: string };
}

export interface Flag {
  id: number;
  reason: string;
  detail: string | null;
  reporter_side: string;
  created_at: string | null;
  connection: {
    id: number;
    business: { id: number; name: string } | null;
    user: { id: number; name: string | null } | null;
  } | null;
  reporter: { id: number; name: string | null } | null;
}

export interface DataRequestRow {
  id: number;
  kind: 'export' | 'erasure';
  status: string;
  requested_at: string | null;
  user: { id: number; name: string | null; phone: string } | null;
}

export interface Banner {
  id: number;
  title: string | null;
  image_url?: string | null;
  image_path?: string | null;
  link_url: string | null;
  position: number;
  is_active: boolean;
}

export interface AppRequirement {
  id: number;
  platform: string;
  minimum_version: string | null;
  minimum_build: number | null;
  is_active: boolean;
}

export interface ActivityEntry {
  id: number;
  description: string;
  causer: { id: number; name: string | null } | null;
  subject_type: string | null;
  subject_id: number | null;
  subject_name: string | null;
  properties: Record<string, unknown> | null;
  created_at: string | null;
}
