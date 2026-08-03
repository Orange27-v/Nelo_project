import Link from 'next/link';
import type { Metadata } from 'next';
import { SearchX } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { ListControls, Pager } from '@/components/list-controls';
import { PageHeader } from '@/components/page-header';
import { AccountStatus, StatusBadge } from '@/components/status-badge';
import { Card, CardContent } from '@/components/ui/card';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { date, number } from '@/lib/format';

export const metadata: Metadata = { title: 'Businesses' };

const TIERS = ['none', 'verified', 'gold', 'pro', 'enterprise'];

export default async function BusinessesPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  await requireAdmin();

  const params = await searchParams;
  const page = await api.businesses(params);

  return (
    <>
      <PageHeader title="Businesses" description="Search by name, email or phone number." />

      <ListControls
        placeholder="Business name or email"
        filters={[
          { name: 'tier', label: 'All tiers', options: TIERS.map((t) => ({ value: t, label: t })) },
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
              title="No businesses found"
              description="Try a different search."
            />
          ) : (
            <DataTable>
              <TableHeader>
                <TableRow>
                  <Th>Name</Th>
                  <Th>Category</Th>
                  <Th>Location</Th>
                  <Th align="right">Connections</Th>
                  <Th>Tier</Th>
                  <Th>Joined</Th>
                  <Th>Status</Th>
                </TableRow>
              </TableHeader>
              <TableBody>
                {page.data.map((business) => (
                  <TableRow key={business.id}>
                    <Td>
                      <Link
                        href={`/businesses/${business.id}`}
                        className="font-medium hover:underline"
                      >
                        {business.name}
                      </Link>
                    </Td>
                    <Td className="text-muted-foreground">{business.category ?? '—'}</Td>
                    <Td className="text-muted-foreground">{business.state ?? '—'}</Td>
                    <Td align="right" numeric>
                      {number(business.active_connections ?? 0)}
                    </Td>
                    <Td>
                      {business.verification_tier === 'none' ? (
                        <span className="text-muted-foreground">—</span>
                      ) : (
                        <StatusBadge tone="info">{business.verification_tier}</StatusBadge>
                      )}
                    </Td>
                    <Td className="text-muted-foreground">{date(business.created_at)}</Td>
                    <Td>
                      <AccountStatus suspendedAt={business.suspended_at} />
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
