import Link from 'next/link';
import type { Metadata } from 'next';
import { CheckCircle2 } from 'lucide-react';

import { DataTable, EmptyState, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { PageHeader } from '@/components/page-header';
import { ReviewActions } from '@/components/review-actions';
import { Card, CardContent } from '@/components/ui/card';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';
import { duration, relative } from '@/lib/format';

import { approveStory, rejectStory } from '../actions';

export const metadata: Metadata = { title: 'Stories' };

export default async function StoriesPage() {
  await requireAdmin();

  const page = await api.pendingStories();

  return (
    <>
      <PageHeader
        title="Stories"
        description="Uploaded and processed, waiting on a decision before they appear in the feed."
      />

      <Card className="gap-0 py-0 overflow-hidden">
        <CardContent className="px-0">
          {page.data.length === 0 ? (
            <EmptyState
              icon={CheckCircle2}
              title="Nothing to review"
              description="Every story has had a decision."
            />
          ) : (
            <DataTable>
              <TableHeader>
                <TableRow>
                  <Th>Business</Th>
                  <Th>Caption</Th>
                  <Th>Type</Th>
                  <Th>Uploaded</Th>
                  <Th align="right" />
                </TableRow>
              </TableHeader>
              <TableBody>
                {page.data.map((story) => (
                  <TableRow key={story.id}>
                    <Td>
                      <Link
                        href={`/businesses/${story.business.id}`}
                        className="font-medium hover:underline"
                      >
                        {story.business.name}
                      </Link>
                    </Td>
                    <Td className="max-w-sm">
                      {story.caption ?? <span className="text-muted-foreground">No caption</span>}
                    </Td>
                    <Td className="text-muted-foreground">
                      {story.kind}
                      {story.duration_seconds ? ` · ${duration(story.duration_seconds)}` : ''}
                    </Td>
                    <Td className="text-muted-foreground">{relative(story.created_at)}</Td>
                    <Td align="right">
                      <ReviewActions
                        rejectPrompt="Why is this being declined? The business is shown this note."
                        rejectField="note"
                        onApprove={approveStory.bind(null, story.id)}
                        onReject={rejectStory.bind(null, story.id)}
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
        Media is not previewed here. Story links are signed and short-lived, and a preview would
        need either a longer-lived link or a proxy.
      </p>
    </>
  );
}
