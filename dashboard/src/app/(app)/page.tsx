import Link from 'next/link';
import {
  ArrowRight,
  Banknote,
  CheckCircle2,
  Landmark,
  TriangleAlert,
  Users,
  Wallet,
} from 'lucide-react';

import { ActivityChart } from '@/components/charts/activity-chart';
import { RewardsChart } from '@/components/charts/rewards-chart';
import { PageHeader, StatCard } from '@/components/page-header';
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import {
  DataTable,
  TableBody,
  TableHeader,
  TableRow,
  Td,
  Th,
} from '@/components/data-table';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { naira, number, percent, signedNaira } from '@/lib/format';
import type { Delta } from '@/lib/types';

const PERIODS = [7, 30, 90];

export default async function DashboardPage({
  searchParams,
}: {
  searchParams: Promise<{ period?: string }>;
}) {
  await requireAdmin();

  const { period } = await searchParams;
  const days = PERIODS.includes(Number(period)) ? Number(period) : 30;

  const [metrics, books] = await Promise.all([
    api.metrics(days),
    // Rendered as a banner rather than allowed to fail the page.
    api.reconcile().catch(() => null),
  ]);

  const { money, growth, queues, rewards, stories } = metrics;

  const queueCards = [
    { href: '/payouts', label: 'Payouts to approve', count: queues.pending_payouts },
    { href: '/stories', label: 'Stories to review', count: queues.pending_stories },
    { href: '/flags', label: 'Open disputes', count: queues.open_flags },
    { href: '/data-requests', label: 'Data requests', count: queues.pending_data_requests },
  ];

  return (
    <>
      <PageHeader
        title="Dashboard"
        description="A summary of the marketplace. Every figure is counted from records; where there is none, the value is zero."
        actions={
          <Tabs value={String(days)}>
            <TabsList>
              {PERIODS.map((value) => (
                <TabsTrigger key={value} value={String(value)} asChild>
                  <Link href={`/?period=${value}`}>{value} days</Link>
                </TabsTrigger>
              ))}
            </TabsList>
          </Tabs>
        }
      />

      {/* The ledger checked against itself. The endpoint answers 409 when the
          balances and the entries disagree. */}
      <Alert variant={books?.sound ? 'default' : 'destructive'}>
        {books?.sound ? <CheckCircle2 /> : <TriangleAlert />}
        <AlertTitle>
          {books === null
            ? 'Ledger check unavailable'
            : books.sound
              ? 'Ledger balanced'
              : 'Ledger out of balance'}
        </AlertTitle>
        <AlertDescription>
          {books === null
            ? 'The reconciliation endpoint did not respond.'
            : `${books.summary} · ${number(books.accounts_checked)} accounts checked.`}
        </AlertDescription>
      </Alert>

      <section className="space-y-3">
        <h2 className="text-sm font-medium text-muted-foreground">Balances</h2>
        <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-5">
          <StatCard
            label="Platform revenue"
            value={naira(money.platform_revenue_kobo)}
            hint="Recognised when a reward clears"
            icon={Landmark}
          />
          <StatCard
            label="Owed to customers"
            value={naira(money.customer_balances_kobo)}
            hint="Available to withdraw"
            icon={Wallet}
          />
          <StatCard
            label="Merchant wallets"
            value={naira(money.merchant_wallets_kobo)}
            hint="Topped up, not yet spent"
            icon={Wallet}
          />
          <StatCard
            label="Held"
            value={naira(money.held_kobo)}
            hint="Reserved against pending rewards"
          />
          {/* Negative by design: this account holds the inverse of everything
              else, which is what makes the total zero. */}
          <StatCard
            label="Settlement"
            value={signedNaira(money.settlement_kobo)}
            hint="External boundary"
          />
        </div>
      </section>

      <section className="space-y-3">
        <h2 className="text-sm font-medium text-muted-foreground">Last {days} days</h2>
        <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
          <Trend label="Sign-ups" value={growth.signups} icon={Users} />
          <Trend label="New businesses" value={growth.businesses} />
          <Trend label="Connections made" value={growth.connections} />
          <Trend label="Connections broken" value={growth.connections_broken} />
        </div>
      </section>

      <Card>
        <CardHeader>
          <CardTitle>Activity</CardTitle>
          <CardDescription>
            Sign-ups and connections per day. Days with nothing on them are shown, so a quiet
            stretch reads as one.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <ActivityChart data={metrics.series} />
        </CardContent>
      </Card>

      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>Connection rewards</CardTitle>
            <CardDescription>
              Value by state. Forfeited means the connection was broken inside its window.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <RewardsChart
              data={(['pending', 'cleared', 'forfeited'] as const).map((state) => ({
                state,
                label: state[0].toUpperCase() + state.slice(1),
                value: rewards.sync[state].total_kobo,
                count: rewards.sync[state].count,
                fill: `var(--color-${state})`,
              }))}
            />
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Awaiting review</CardTitle>
            <CardDescription>Items that need someone to act on them.</CardDescription>
          </CardHeader>
          <CardContent className="grid gap-2 sm:grid-cols-2">
            {queueCards.map((queue) => (
              <Link
                key={queue.href}
                href={queue.href}
                className="group flex items-center justify-between rounded-lg border px-3 py-2.5 transition-colors hover:bg-muted"
              >
                <span className="text-sm">{queue.label}</span>
                <span className="flex items-center gap-1.5">
                  <span className="tabular text-sm font-semibold">{number(queue.count)}</span>
                  <ArrowRight className="size-3.5 text-muted-foreground transition-transform group-hover:translate-x-0.5" />
                </span>
              </Link>
            ))}
          </CardContent>
        </Card>
      </div>

      <Card className="gap-0 py-0 overflow-hidden">
        <CardHeader className="py-4">
          <CardTitle>Rewards in full</CardTitle>
          <CardDescription>
            The same figures as a table, with story-view rewards alongside.
          </CardDescription>
        </CardHeader>
        <CardContent className="px-0">
          <DataTable>
            <TableHeader>
              <TableRow>
                <Th>State</Th>
                <Th align="right">Connections</Th>
                <Th align="right">Story views</Th>
              </TableRow>
            </TableHeader>
            <TableBody>
              {(['pending', 'cleared', 'forfeited'] as const).map((status) => (
                <TableRow key={status}>
                  <Td className="capitalize">{status}</Td>
                  <Td align="right" numeric>
                    {naira(rewards.sync[status].total_kobo)}
                    <span className="ml-1.5 text-xs text-muted-foreground">
                      {number(rewards.sync[status].count)}
                    </span>
                  </Td>
                  <Td align="right" numeric>
                    {naira(rewards.story_views[status].total_kobo)}
                    <span className="ml-1.5 text-xs text-muted-foreground">
                      {number(rewards.story_views[status].count)}
                    </span>
                  </Td>
                </TableRow>
              ))}
            </TableBody>
          </DataTable>
        </CardContent>
      </Card>

      <section className="space-y-3">
        <h2 className="text-sm font-medium text-muted-foreground">Stories, last {days} days</h2>
        <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
          <StatCard label="Published" value={number(stories.published)} />
          <StatCard label="Views" value={number(stories.views)} />
          <StatCard
            label="Qualified views"
            value={number(stories.qualified_views)}
            hint="Met the watch-time rule and were charged"
          />
          <StatCard
            label="Campaign spend"
            value={naira(stories.campaign_spend_kobo)}
            icon={Banknote}
          />
        </div>
      </section>

      <p className="text-xs text-muted-foreground">
        {number(growth.total_users)} customers and {number(growth.total_businesses)} businesses in
        total. {number(growth.suspended_users)} customers and{' '}
        {number(growth.suspended_businesses)} businesses are currently suspended.
      </p>
    </>
  );
}

function Trend({
  label,
  value,
  icon,
}: {
  label: string;
  value: Delta;
  icon?: React.ComponentType<{ className?: string }>;
}) {
  const change = percent(value.delta);

  return (
    <StatCard
      label={label}
      value={number(value.current)}
      icon={icon}
      // A dash rather than a percentage when the previous window was empty.
      hint={change ? `${change} on the previous period` : 'No previous period to compare'}
    />
  );
}
