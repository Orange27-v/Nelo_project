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

/** Shown in place of rows when a list has nothing in it. */
export function EmptyState({
  title,
  description,
}: {
  title: string;
  description?: string;
}) {
  return (
    <div className="flex flex-col items-center justify-center gap-1 px-6 py-16 text-center">
      <p className="text-sm font-medium">{title}</p>
      {description && <p className="text-sm text-muted-foreground max-w-md">{description}</p>}
    </div>
  );
}
