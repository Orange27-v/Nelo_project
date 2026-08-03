import Link from 'next/link';
import type { Metadata } from 'next';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { PageHeader } from '@/components/page-header';
import { StatusBadge } from '@/components/status-badge';
import { CheckCircle2 } from 'lucide-react';

import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { relative } from '@/lib/format';

export const metadata: Metadata = { title: 'Data requests' };

export default async function DataRequestsPage() {
  await requireAdmin();

  const page = await api.dataRequests();

  return (
    <>
      <PageHeader
        title="Data requests"
        description="Export and erasure requests. Both are handled from the customer's own page."
      />

      <Card className="gap-0 py-0 overflow-hidden">
        <CardContent className="px-0">
          {page.data.length === 0 ? (
            <EmptyState
              icon={CheckCircle2}
              title="No outstanding requests"
              description="No export or erasure request is waiting."
            />
          ) : (
            <DataTable>
              <TableHeader>
                <TableRow>
                  <Th>Customer</Th>
                  <Th>Type</Th>
                  <Th>Requested</Th>
                  <Th align="right" />
                </TableRow>
              </TableHeader>
              <TableBody>
                {page.data.map((request) => (
                  <TableRow key={request.id}>
                    <Td>
                      {request.user ? (
                        <>
                          <Link
                            href={`/users/${request.user.id}`}
                            className="font-medium hover:underline"
                          >
                            {request.user.name ?? 'Unnamed'}
                          </Link>
                          <p className="tabular text-xs text-muted-foreground">
                            {request.user.phone}
                          </p>
                        </>
                      ) : (
                        <span className="text-muted-foreground">Account already anonymised</span>
                      )}
                    </Td>
                    <Td>
                      <StatusBadge tone={request.kind === 'erasure' ? 'danger' : 'info'}>
                        {request.kind}
                      </StatusBadge>
                    </Td>
                    <Td className="text-muted-foreground">{relative(request.requested_at)}</Td>
                    <Td align="right">
                      {request.user && (
                        <Button variant="outline" size="sm" asChild>
                          <Link href={`/users/${request.user.id}`}>Open account</Link>
                        </Button>
                      )}
                    </Td>
                  </TableRow>
                ))}
              </TableBody>
            </DataTable>
          )}
        </CardContent>
      </Card>

      <p className="text-xs text-muted-foreground">
        Erasure anonymises the profile rather than deleting the record, because financial history
        has to be retained.
      </p>
    </>
  );
}
