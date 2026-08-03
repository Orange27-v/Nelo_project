import Link from 'next/link';
import type { Metadata } from 'next';
import { History } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { Pager } from '@/components/list-controls';
import { PageHeader } from '@/components/page-header';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { dateTime } from '@/lib/format';

export const metadata: Metadata = { title: 'Activity' };

/** The entries someone would reasonably want to filter to. */
const ACTIONS = [
  { value: 'user.suspended', label: 'Customer suspended' },
  { value: 'user.restored', label: 'Customer restored' },
  { value: 'user.anonymised', label: 'Customer anonymised' },
  { value: 'business.suspended', label: 'Business suspended' },
  { value: 'business.restored', label: 'Business restored' },
  { value: 'business.verification_set', label: 'Tier changed' },
  { value: 'platform_rates.updated', label: 'Rates changed' },
  { value: 'admin.created', label: 'Administrator added' },
  { value: 'admin.disabled', label: 'Access removed' },
  { value: 'admin.role_changed', label: 'Role changed' },
];

function subjectHref(type: string | null, id: number | null): string | null {
  if (!id) return null;
  if (type === 'User') return `/users/${id}`;
  if (type === 'Business') return `/businesses/${id}`;

  return null;
}

export default async function ActivityPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  await requireAdmin();

  const params = await searchParams;
  const page = await api.activity(params);

  return (
    <>
      <PageHeader
        title="Activity"
        description="A record of administrator actions. There is no endpoint that edits or removes an entry."
      />

      <div className="flex flex-wrap gap-2">
        <Button variant={params.log_name ? 'outline' : 'secondary'} size="sm" asChild>
          <Link href="/activity">All</Link>
        </Button>
        {ACTIONS.map((action) => (
          <Button
            key={action.value}
            variant={params.log_name === action.value ? 'secondary' : 'outline'}
            size="sm"
            asChild
          >
            <Link href={`/activity?log_name=${action.value}`}>{action.label}</Link>
          </Button>
        ))}
      </div>

      <Card className="gap-0 py-0 overflow-hidden">
        <CardContent className="px-0">
          {page.data.length === 0 ? (
            <EmptyState
              icon={History}
              title="Nothing recorded yet"
              description="Administrator actions appear here as they happen."
            />
          ) : (
            <DataTable>
              <TableHeader>
                <TableRow>
                  <Th>When</Th>
                  <Th>Who</Th>
                  <Th>Action</Th>
                  <Th>Record</Th>
                  <Th>Details</Th>
                </TableRow>
              </TableHeader>
              <TableBody>
                {page.data.map((entry) => {
                  const href = subjectHref(entry.subject_type, entry.subject_id);

                  return (
                    <TableRow key={entry.id}>
                      <Td className="whitespace-nowrap text-muted-foreground">
                        {dateTime(entry.created_at)}
                      </Td>
                      <Td>
                        {/* Empty for anything the system did on a schedule. */}
                        {entry.causer?.name ?? (
                          <span className="text-muted-foreground">System</span>
                        )}
                      </Td>
                      <Td className="font-medium">{entry.description}</Td>
                      <Td>
                        {href ? (
                          <Link href={href} className="hover:underline">
                            {entry.subject_name ?? `${entry.subject_type} ${entry.subject_id}`}
                          </Link>
                        ) : (
                          <span className="text-muted-foreground">
                            {entry.subject_name ??
                              (entry.subject_type
                                ? `${entry.subject_type} ${entry.subject_id}`
                                : '—')}
                          </span>
                        )}
                      </Td>
                      <Td className="max-w-md">
                        {entry.properties && Object.keys(entry.properties).length > 0 ? (
                          <span className="font-mono text-xs text-muted-foreground break-words">
                            {JSON.stringify(entry.properties)}
                          </span>
                        ) : (
                          <span className="text-muted-foreground">—</span>
                        )}
                      </Td>
                    </TableRow>
                  );
                })}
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
