'use client';

import { useRouter, useSearchParams } from 'next/navigation';
import Link from 'next/link';
import { Search } from 'lucide-react';

import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { number } from '@/lib/format';

/**
 * Filters live in the URL, so a filtered list can be shared as a link and the
 * back button behaves. Changing a filter resets to the first page.
 */
export function ListControls({
  placeholder,
  filters = [],
}: {
  placeholder: string;
  filters?: { name: string; label: string; options: { value: string; label: string }[] }[];
}) {
  const router = useRouter();
  const params = useSearchParams();

  function apply(changes: Record<string, string>) {
    const next = new URLSearchParams(params.toString());

    for (const [key, value] of Object.entries(changes)) {
      if (value && value !== 'all') {
        next.set(key, value);
      } else {
        next.delete(key);
      }
    }

    next.delete('page');
    router.push(`?${next.toString()}`);
  }

  return (
    <div className="flex flex-wrap items-center gap-2">
      <form
        className="relative flex-1 min-w-56"
        onSubmit={(event) => {
          event.preventDefault();
          const data = new FormData(event.currentTarget);
          apply({ q: String(data.get('q') ?? '').trim() });
        }}
      >
        <Search className="pointer-events-none absolute left-2.5 top-1/2 size-3.5 -translate-y-1/2 text-muted-foreground" />
        <Input
          name="q"
          type="search"
          defaultValue={params.get('q') ?? ''}
          placeholder={placeholder}
          aria-label={placeholder}
          className="pl-8"
        />
      </form>

      {filters.map((filter) => (
        <Select
          key={filter.name}
          defaultValue={params.get(filter.name) ?? 'all'}
          onValueChange={(value) => apply({ [filter.name]: value })}
        >
          <SelectTrigger className="w-auto min-w-36" aria-label={filter.label}>
            <SelectValue placeholder={filter.label} />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="all">{filter.label}</SelectItem>
            {filter.options.map((option) => (
              <SelectItem key={option.value} value={option.value}>
                {option.label}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      ))}
    </div>
  );
}

/** Keeps the other query parameters, so paging does not drop the search. */
export function Pager({
  page,
  lastPage,
  total,
  params,
}: {
  page: number;
  lastPage: number;
  total: number;
  params: Record<string, string | undefined>;
}) {
  const href = (target: number) => {
    const next = new URLSearchParams();

    for (const [key, value] of Object.entries(params)) {
      if (value && key !== 'page') next.set(key, value);
    }

    next.set('page', String(target));

    return `?${next.toString()}`;
  };

  return (
    <div className="flex items-center justify-between gap-3 border-t px-4 py-3">
      <p className="text-xs text-muted-foreground">
        {lastPage > 1 ? `Page ${number(page)} of ${number(lastPage)} · ` : ''}
        {number(total)} {total === 1 ? 'record' : 'records'}
      </p>

      {lastPage > 1 && (
        <div className="flex gap-2">
          <Button variant="outline" size="sm" asChild disabled={page <= 1}>
            <Link href={href(Math.max(1, page - 1))}>Previous</Link>
          </Button>
          <Button variant="outline" size="sm" asChild disabled={page >= lastPage}>
            <Link href={href(Math.min(lastPage, page + 1))}>Next</Link>
          </Button>
        </div>
      )}
    </div>
  );
}
