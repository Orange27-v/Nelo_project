import { Inbox } from 'lucide-react';

import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { cn } from '@/lib/utils';

/**
 * Small wrappers over the shadcn table so every list screen looks the same.
 * Wide tables scroll inside their own container rather than the page.
 */

export function DataTable({ children }: { children: React.ReactNode }) {
  return (
    <div className="w-full overflow-x-auto">
      <Table>{children}</Table>
    </div>
  );
}

export { TableBody, TableHeader, TableRow };

export function Th({ children, align }: { children?: React.ReactNode; align?: 'right' }) {
  return (
    <TableHead className={cn('whitespace-nowrap', align === 'right' && 'text-right')}>
      {children}
    </TableHead>
  );
}

export function Td({
  children,
  align,
  numeric,
  className,
}: {
  children?: React.ReactNode;
  align?: 'right';
  numeric?: boolean;
  className?: string;
}) {
  return (
    <TableCell
      className={cn(align === 'right' && 'text-right', numeric && 'tabular', className)}
    >
      {children}
    </TableCell>
  );
}

/**
 * Shown in place of rows when a list has nothing in it.
 *
 * An empty queue is usually good news, so this reads as a resting state rather
 * than a failure: a muted mark, a plain sentence, and no colour.
 */
export function EmptyState({
  title,
  description,
  icon: Icon = Inbox,
  action,
}: {
  title: string;
  description?: string;
  icon?: React.ComponentType<{ className?: string }>;
  action?: React.ReactNode;
}) {
  return (
    <div className="flex flex-col items-center justify-center gap-3 px-6 py-16 text-center">
      <div
        className="flex size-11 items-center justify-center rounded-full bg-muted text-muted-foreground"
        aria-hidden
      >
        <Icon className="size-5" />
      </div>
      <div className="space-y-1">
        <p className="text-sm font-medium">{title}</p>
        {description && (
          <p className="mx-auto max-w-sm text-sm text-muted-foreground">{description}</p>
        )}
      </div>
      {action}
    </div>
  );
}
