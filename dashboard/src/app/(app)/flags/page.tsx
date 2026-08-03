import Link from 'next/link';
import type { Metadata } from 'next';
import { CheckCircle2 } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { PageHeader } from '@/components/page-header';
import { ReviewActions } from '@/components/review-actions';
import { Card, CardContent } from '@/components/ui/card';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { relative } from '@/lib/format';

import { dismissFlag, upholdFlag } from '../actions';

export const metadata: Metadata = { title: 'Disputes' };

export default async function FlagsPage() {
  await requireAdmin();

  const page = await api.flags();

  return (
    <>
      <PageHeader
        title="Disputes"
        description="Connections that one side has reported. Upholding forfeits the reward; dismissing leaves it to clear."
      />

      <Card className="gap-0 py-0 overflow-hidden">
        <CardContent className="px-0">
          {page.data.length === 0 ? (
            <EmptyState
              icon={CheckCircle2}
              title="No open disputes"
              description="Nothing has been reported that still needs a decision."
            />
          ) : (
            <DataTable>
              <TableHeader>
                <TableRow>
                  <Th>Reported by</Th>
                  <Th>Connection</Th>
                  <Th>Reason</Th>
                  <Th>Raised</Th>
                  <Th align="right" />
                </TableRow>
              </TableHeader>
              <TableBody>
                {page.data.map((flag) => (
                  <TableRow key={flag.id}>
                    <Td>
                      {flag.reporter?.name ?? 'Unknown'}
                      <p className="text-xs text-muted-foreground">the {flag.reporter_side}</p>
                    </Td>
                    <Td className="text-muted-foreground">
                      {flag.connection?.business && (
                        <Link
                          href={`/businesses/${flag.connection.business.id}`}
                          className="hover:underline"
                        >
                          {flag.connection.business.name}
                        </Link>
                      )}
                      {flag.connection?.user && (
                        <>
                          {' — '}
                          <Link
                            href={`/users/${flag.connection.user.id}`}
                            className="hover:underline"
                          >
                            {flag.connection.user.name ?? 'Unnamed'}
                          </Link>
                        </>
                      )}
                    </Td>
                    <Td className="max-w-sm">
                      <p className="font-medium">{flag.reason}</p>
                      {flag.detail && (
                        <p className="mt-0.5 text-xs text-muted-foreground">{flag.detail}</p>
                      )}
                    </Td>
                    <Td className="text-muted-foreground">{relative(flag.created_at)}</Td>
                    <Td align="right">
                      <ReviewActions
                        approveLabel="Uphold"
                        rejectLabel="Dismiss"
                        rejectPrompt="An optional note, recorded with the decision."
                        rejectField="note"
                        onApprove={upholdFlag.bind(null, flag.id, undefined)}
                        onReject={dismissFlag.bind(null, flag.id)}
                      />
                    </Td>
                  </TableRow>
                ))}
              </TableBody>
            </DataTable>
          )}
        </CardContent>
      </Card>
    </>
  );
}
