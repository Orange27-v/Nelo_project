import Link from 'next/link';
import type { Metadata } from 'next';
import { Banknote } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { PageHeader, StatCard } from '@/components/page-header';
import { AccountStatus, PayoutStatus, StatusBadge } from '@/components/status-badge';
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
import { isOwner, requireAdmin } from '@/lib/dal';
import { date, dateTime, naira, number } from '@/lib/format';

import { restoreUser, suspendUser } from '../../actions';
import { EraseUser } from './erase-user';

export const metadata: Metadata = { title: 'Customer' };

function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div className="flex items-start justify-between gap-4 py-2">
      <dt className="text-sm text-muted-foreground">{label}</dt>
      <dd className="text-sm text-right break-words">{children}</dd>
    </div>
  );
}

export default async function UserPage({ params }: { params: Promise<{ id: string }> }) {
  const session = await requireAdmin();
  const { id } = await params;

  const user = await api.user(id);

  return (
    <>
      <PageHeader
        title={user.name ?? 'Unnamed customer'}
        description={user.phone}
        actions={<AccountStatus suspendedAt={user.suspended_at} />}
      />

      <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard label="Available" value={naira(user.available_kobo)} hint="Ready to withdraw" />
        <StatCard
          label="Pending"
          value={naira(user.pending_kobo)}
          hint="Still within the clearance window"
        />
        <StatCard label="Active connections" value={number(user.connections.active)} />
        <StatCard label="Broken connections" value={number(user.connections.broken)} />
      </div>

      <div className="grid gap-6 lg:grid-cols-3">
        <div className="space-y-6 lg:col-span-2">
          <Card className="gap-0 py-0 overflow-hidden">
            <CardHeader className="py-4">
              <CardTitle>Rewards</CardTitle>
              <CardDescription>
                A forfeited reward is a connection broken within its window.
              </CardDescription>
            </CardHeader>
            <CardContent className="px-0">
              <DataTable>
                <TableHeader>
                  <TableRow>
                    <Th>State</Th>
                    <Th align="right">Count</Th>
                    <Th align="right">Value</Th>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {(['pending', 'cleared', 'forfeited'] as const).map((status) => (
                    <TableRow key={status}>
                      <Td className="capitalize">{status}</Td>
                      <Td align="right" numeric>
                        {number(user.rewards[status].count)}
                      </Td>
                      <Td align="right" numeric>
                        {naira(user.rewards[status].total_kobo)}
                      </Td>
                    </TableRow>
                  ))}
                </TableBody>
              </DataTable>
            </CardContent>
          </Card>

          <Card className="gap-0 py-0 overflow-hidden">
            <CardHeader className="py-4">
              <CardTitle>Withdrawals</CardTitle>
              <CardDescription>The ten most recent.</CardDescription>
            </CardHeader>
            <CardContent className="px-0">
              {user.payouts.length === 0 ? (
                <EmptyState icon={Banknote} title="No withdrawals yet" />
              ) : (
                <DataTable>
                  <TableHeader>
                    <TableRow>
                      <Th>Requested</Th>
                      <Th align="right">Amount</Th>
                      <Th>Status</Th>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {user.payouts.map((payout) => (
                      <TableRow key={payout.id}>
                        <Td className="text-muted-foreground">{date(payout.requested_at)}</Td>
                        <Td align="right" numeric>
                          {naira(payout.amount_kobo)}
                        </Td>
                        <Td>
                          <PayoutStatus status={payout.status} />
                          {payout.failure_reason && (
                            <p className="mt-1 text-xs text-muted-foreground">
                              {payout.failure_reason}
                            </p>
                          )}
                        </Td>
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
              <CardDescription>
                Whether this customer can be found by businesses, and why.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <dl className="divide-y">
                <Field label="Visible to businesses">
                  {user.is_reachable ? (
                    <StatusBadge tone="success">Yes</StatusBadge>
                  ) : (
                    <StatusBadge tone="warning">No</StatusBadge>
                  )}
                </Field>
                <Field label="Allows syncing">{user.allow_syncing ? 'Yes' : 'No'}</Field>
                <Field label="Earnings paused">{user.pause_earnings ? 'Yes' : 'No'}</Field>
                <Field label="Contact permission">{user.contact_permission ? 'Yes' : 'No'}</Field>
                <Field label="Phone verified">{date(user.phone_verified_at)}</Field>
                <Field label="Interests">
                  {user.interests.length > 0 ? user.interests.join(', ') : '—'}
                </Field>
                <Field label="Location">
                  {[user.lga, user.state].filter(Boolean).join(', ') || '—'}
                </Field>
                <Field label="Last active">{dateTime(user.last_active_at)}</Field>
                <Field label="Joined">{date(user.created_at)}</Field>
              </dl>
            </CardContent>
          </Card>
        </div>

        <div className="space-y-6">
          {user.business && (
            <Card>
              <CardHeader>
                <CardTitle>Business profile</CardTitle>
              </CardHeader>
              <CardContent className="space-y-1">
                <Link
                  href={`/businesses/${user.business.id}`}
                  className="font-medium hover:underline"
                >
                  {user.business.name}
                </Link>
                <p className="text-sm text-muted-foreground">
                  Tier: {user.business.verification_tier}
                  {user.business.suspended_at ? ' · suspended' : ''}
                </p>
                <Separator className="my-2" />
                <p className="text-xs text-muted-foreground">
                  Suspending one profile does not suspend the other.
                </p>
              </CardContent>
            </Card>
          )}

          <Card>
            <CardHeader>
              <CardTitle>Access</CardTitle>
            </CardHeader>
            <CardContent>
              <SuspendControls
                noun="customer"
                suspendedAt={user.suspended_at}
                suspensionReason={user.suspension_reason}
                onSuspend={suspendUser.bind(null, user.id)}
                onRestore={restoreUser.bind(null, user.id)}
              />
            </CardContent>
          </Card>

          {isOwner(session.role) && (
            <Card>
              <CardHeader>
                <CardTitle>Data protection</CardTitle>
                <CardDescription>Handling an erasure request.</CardDescription>
              </CardHeader>
              <CardContent>
                <EraseUser id={user.id} alreadyAnonymised={user.anonymised_at !== null} />
              </CardContent>
            </Card>
          )}
        </div>
      </div>
    </>
  );
}
