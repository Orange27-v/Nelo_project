import Link from 'next/link';
import type { Metadata } from 'next';
import { Images } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { PageHeader, StatCard } from '@/components/page-header';
import { AccountStatus, ModerationStatus } from '@/components/status-badge';
import { SuspendControls } from '@/components/suspend-controls';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';
import { Separator } from '@/components/ui/separator';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { date, naira, number } from '@/lib/format';

import { restoreBusiness, suspendBusiness } from '../../actions';
import { VerificationControl } from './verification';

export const metadata: Metadata = { title: 'Business' };

function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div className="flex items-start justify-between gap-4 py-2">
      <dt className="text-sm text-muted-foreground">{label}</dt>
      <dd className="text-sm text-right break-words">{children}</dd>
    </div>
  );
}

export default async function BusinessPage({ params }: { params: Promise<{ id: string }> }) {
  await requireAdmin();

  const { id } = await params;
  const business = await api.business(id);

  return (
    <>
      <PageHeader
        title={business.name}
        description={[business.category, business.state].filter(Boolean).join(' · ') || undefined}
        actions={<AccountStatus suspendedAt={business.suspended_at} />}
      />

      <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard label="Wallet" value={naira(business.wallet_kobo)} hint="Available to spend" />
        <StatCard
          label="Held"
          value={naira(business.held_kobo)}
          hint="Reserved against pending rewards"
        />
        <StatCard label="Spent" value={naira(business.spent_kobo)} hint="On cleared connections" />
        <StatCard label="Active connections" value={number(business.connections.active)} />
      </div>

      <div className="grid gap-6 lg:grid-cols-3">
        <div className="space-y-6 lg:col-span-2">
          <Card className="gap-0 py-0 overflow-hidden">
            <CardHeader className="py-4">
              <CardTitle>Stories</CardTitle>
              <CardDescription>The ten most recent.</CardDescription>
            </CardHeader>
            <CardContent className="px-0">
              {business.stories.length === 0 ? (
                <EmptyState icon={Images} title="No stories posted" />
              ) : (
                <DataTable>
                  <TableHeader>
                    <TableRow>
                      <Th>Caption</Th>
                      <Th>Type</Th>
                      <Th align="right">Views</Th>
                      <Th>Review</Th>
                      <Th>Published</Th>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {business.stories.map((story) => (
                      <TableRow key={story.id}>
                        <Td className="max-w-xs truncate">{story.caption ?? '—'}</Td>
                        <Td className="text-muted-foreground">{story.kind}</Td>
                        <Td align="right" numeric>
                          {number(story.view_count)}
                        </Td>
                        <Td>
                          <ModerationStatus status={story.moderation_status} />
                        </Td>
                        <Td className="text-muted-foreground">{date(story.published_at)}</Td>
                      </TableRow>
                    ))}
                  </TableBody>
                </DataTable>
              )}
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle>Profile</CardTitle>
            </CardHeader>
            <CardContent>
              <dl className="divide-y">
                <Field label="Tagline">{business.tagline ?? '—'}</Field>
                <Field label="Email">{business.email ?? '—'}</Field>
                <Field label="Phone">{business.phone ?? '—'}</Field>
                <Field label="Location">
                  {[business.lga, business.state].filter(Boolean).join(', ') || '—'}
                </Field>
                <Field label="Target interests">
                  {business.target_interests.length > 0
                    ? business.target_interests.join(', ')
                    : '—'}
                </Field>
                <Field label="Accepts sync requests">
                  {business.allow_business_sync ? 'Yes' : 'No'}
                </Field>
                <Field label="Verified on">{date(business.verified_at)}</Field>
                <Field label="Broken connections">{number(business.connections.broken)}</Field>
                <Field label="Joined">{date(business.created_at)}</Field>
              </dl>
            </CardContent>
          </Card>
        </div>

        <div className="space-y-6">
          <Card>
            <CardHeader>
              <CardTitle>Owner</CardTitle>
            </CardHeader>
            <CardContent className="space-y-1">
              <Link href={`/users/${business.owner.id}`} className="font-medium hover:underline">
                {business.owner.name ?? 'Unnamed'}
              </Link>
              <p className="tabular text-sm text-muted-foreground">{business.owner.phone}</p>
              <Separator className="my-2" />
              <p className="text-xs text-muted-foreground">
                The customer account this business sits on. Suspending one does not suspend the
                other.
              </p>
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle>Verification</CardTitle>
            </CardHeader>
            <CardContent>
              <VerificationControl id={business.id} tier={business.verification_tier} />
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle>Access</CardTitle>
            </CardHeader>
            <CardContent>
              <SuspendControls
                noun="business"
                suspendedAt={business.suspended_at}
                suspensionReason={business.suspension_reason}
                onSuspend={suspendBusiness.bind(null, business.id)}
                onRestore={restoreBusiness.bind(null, business.id)}
              />
            </CardContent>
          </Card>
        </div>
      </div>
    </>
  );
}
