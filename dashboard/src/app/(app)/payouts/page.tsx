import Link from 'next/link';
import type { Metadata } from 'next';
import { CheckCircle2, Info } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { PageHeader } from '@/components/page-header';
import { ReviewActions } from '@/components/review-actions';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Card, CardContent } from '@/components/ui/card';
import * as api from '@/lib/api';
import { canReleaseMoney, requireAdmin } from '@/lib/dal';
import { naira, relative } from '@/lib/format';

import { approvePayout, rejectPayout } from '../actions';

export const metadata: Metadata = { title: 'Payouts' };

export default async function PayoutsPage() {
  const session = await requireAdmin();
  const page = await api.pendingPayouts();

  const mayRelease = canReleaseMoney(session.role);

  return (
    <>
      <PageHeader
        title="Payouts"
        description="Withdrawals above the automatic approval limit wait here. Smaller ones are released without review."
      />

      {!mayRelease && (
        <Alert>
          <Info />
          <AlertDescription>
            You can view this queue. Releasing a payout requires the finance or owner role.
          </AlertDescription>
        </Alert>
      )}

      <Card className="gap-0 py-0 overflow-hidden">
        <CardContent className="px-0">
          {page.data.length === 0 ? (
            <EmptyState
              icon={CheckCircle2}
              title="Nothing to approve"
              description="Every withdrawal has been dealt with."
            />
          ) : (
            <DataTable>
              <TableHeader>
                <TableRow>
                  <Th>Customer</Th>
                  <Th align="right">Amount</Th>
                  <Th>Destination</Th>
                  <Th>Requested</Th>
                  <Th align="right" />
                </TableRow>
              </TableHeader>
              <TableBody>
                {page.data.map((payout) => (
                  <TableRow key={payout.id}>
                    <Td>
                      <Link
                        href={`/users/${payout.user.id}`}
                        className="font-medium hover:underline"
                      >
                        {payout.user.name ?? 'Unnamed'}
                      </Link>
                      <p className="tabular text-xs text-muted-foreground">{payout.user.phone}</p>
                    </Td>
                    <Td align="right" numeric className="font-medium">
                      {naira(payout.amount_kobo)}
                    </Td>
                    <Td className="text-muted-foreground">
                      {payout.bank_account ? (
                        <>
                          <p>{payout.bank_account.account_name}</p>
                          <p className="tabular text-xs">
                            {payout.bank_account.bank_name} · {payout.bank_account.account_number}
                          </p>
                        </>
                      ) : (
                        '—'
                      )}
                    </Td>
                    <Td className="text-muted-foreground">{relative(payout.requested_at)}</Td>
                    <Td align="right">
                      <ReviewActions
                        approveLabel="Release"
                        rejectPrompt="Why is this being declined? The customer is told, and the amount returns to their balance."
                        rejectField="reason"
                        canAct={mayRelease}
                        deniedReason="Finance or owner only"
                        onApprove={approvePayout.bind(null, payout.id)}
                        onReject={rejectPayout.bind(null, payout.id)}
                      />
                    </Td>
                  </TableRow>
                ))}
              </TableBody>
            </DataTable>
          )}
        </CardContent>
      </Card>

      <p className="text-xs text-muted-foreground">
        Declining returns the amount to the customer with a balancing entry. The ledger only ever
        appends, so nothing is removed.
      </p>
    </>
  );
}
