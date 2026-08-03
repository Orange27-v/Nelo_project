import Link from 'next/link';
import type { Metadata } from 'next';
import { SearchX } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { ListControls, Pager } from '@/components/list-controls';
import { PageHeader } from '@/components/page-header';
import { AccountStatus } from '@/components/status-badge';
import { Card, CardContent } from '@/components/ui/card';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { date, naira } from '@/lib/format';

export const metadata: Metadata = { title: 'Customers' };

export default async function UsersPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  await requireAdmin();

  const params = await searchParams;
  const page = await api.users(params);

  return (
    <>
      <PageHeader
        title="Customers"
        description="Search by name or phone number. Numbers are stored in international format, but the local form works too."
      />

      <ListControls
        placeholder="Name or phone number"
        filters={[
          {
            name: 'suspended',
            label: 'All statuses',
            options: [
              { value: '1', label: 'Suspended' },
              { value: '0', label: 'Active' },
            ],
          },
        ]}
      />

      <Card className="gap-0 py-0 overflow-hidden">
        <CardContent className="px-0">
          {page.data.length === 0 ? (
            <EmptyState
              icon={SearchX}
              title="No customers found"
              description="Try a different name or phone number."
            />
          ) : (
            <DataTable>
              <TableHeader>
                <TableRow>
                  <Th>Name</Th>
                  <Th>Phone</Th>
                  <Th>Location</Th>
                  <Th align="right">Balance</Th>
                  <Th>Joined</Th>
                  <Th>Status</Th>
                </TableRow>
              </TableHeader>
              <TableBody>
                {page.data.map((user) => (
                  <TableRow key={user.id}>
                    <Td>
                      <Link href={`/users/${user.id}`} className="font-medium hover:underline">
                        {user.name ?? 'Unnamed'}
                      </Link>
                      {user.has_business && (
                        <span className="ml-2 text-xs text-muted-foreground">Has a business</span>
                      )}
                    </Td>
                    <Td numeric className="text-muted-foreground">
                      {user.phone}
                    </Td>
                    <Td className="text-muted-foreground">
                      {[user.lga, user.state].filter(Boolean).join(', ') || '—'}
                    </Td>
                    <Td align="right" numeric>
                      {naira(user.available_kobo)}
                    </Td>
                    <Td className="text-muted-foreground">{date(user.created_at)}</Td>
                    <Td>
                      <AccountStatus suspendedAt={user.suspended_at} />
                    </Td>
                  </TableRow>
                ))}
              </TableBody>
            </DataTable>
          )}
        </CardContent>

        <Pager
          page={page.current_page}
          lastPage={page.last_page}
          total={page.total}
          params={params}
        />
      </Card>
    </>
  );
}
