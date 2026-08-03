'use client';

import { Area, AreaChart, CartesianGrid, XAxis, YAxis } from 'recharts';

import {
  ChartConfig,
  ChartContainer,
  ChartLegend,
  ChartLegendContent,
  ChartTooltip,
  ChartTooltipContent,
} from '@/components/ui/chart';
import { number } from '@/lib/format';

/**
 * Sign-ups and connections over the selected window.
 *
 * Two series on one axis. Both are counts of people-shaped events, so they
 * share a scale honestly — a second y-axis would let two unrelated ranges be
 * drawn as if they tracked each other.
 *
 * The API returns a row for every day including the empty ones, so a quiet
 * week reads as a flat line at zero rather than a straight line drawn between
 * the two days either side of it.
 */
const config = {
  signups: { label: 'Sign-ups', color: 'var(--chart-1)' },
  connections: { label: 'Connections', color: 'var(--chart-2)' },
} satisfies ChartConfig;

export interface ActivityPoint {
  date: string;
  signups: number;
  connections: number;
}

function shortDate(iso: string) {
  return new Date(iso).toLocaleDateString('en-NG', { day: 'numeric', month: 'short' });
}

export function ActivityChart({ data }: { data: ActivityPoint[] }) {
  return (
    <ChartContainer config={config} className="aspect-auto h-64 w-full">
      <AreaChart data={data} margin={{ left: 4, right: 8, top: 8 }}>
        <defs>
          {/* A wash rather than a saturated block, so the line stays the
              thing being read and two overlapping areas remain legible. */}
          {(['signups', 'connections'] as const).map((key) => (
            <linearGradient key={key} id={`fill-${key}`} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor={`var(--color-${key})`} stopOpacity={0.18} />
              <stop offset="100%" stopColor={`var(--color-${key})`} stopOpacity={0.02} />
            </linearGradient>
          ))}
        </defs>

        {/* Horizontal only, hairline, solid — the x positions are already
            given by the labels. */}
        <CartesianGrid vertical={false} strokeDasharray="0" className="stroke-border" />

        <XAxis
          dataKey="date"
          tickLine={false}
          axisLine={false}
          tickMargin={8}
          minTickGap={28}
          tickFormatter={shortDate}
          className="text-xs"
        />
        <YAxis
          tickLine={false}
          axisLine={false}
          tickMargin={8}
          width={36}
          allowDecimals={false}
          tickFormatter={(value: number) => number(value)}
          className="text-xs"
        />

        <ChartTooltip
          cursor={{ strokeDasharray: '0' }}
          content={
            <ChartTooltipContent
              labelFormatter={(value) =>
                new Date(String(value)).toLocaleDateString('en-NG', {
                  weekday: 'short',
                  day: 'numeric',
                  month: 'long',
                })
              }
            />
          }
        />

        <Area
          dataKey="signups"
          type="monotone"
          stroke="var(--color-signups)"
          strokeWidth={2}
          fill="url(#fill-signups)"
          // Dots only on hover; one per day would be noise across 90 points.
          dot={false}
          activeDot={{ r: 4, strokeWidth: 2, className: 'stroke-background' }}
        />
        <Area
          dataKey="connections"
          type="monotone"
          stroke="var(--color-connections)"
          strokeWidth={2}
          fill="url(#fill-connections)"
          dot={false}
          activeDot={{ r: 4, strokeWidth: 2, className: 'stroke-background' }}
        />

        {/* Two series, so identity is never carried by colour alone. */}
        <ChartLegend content={<ChartLegendContent />} />
      </AreaChart>
    </ChartContainer>
  );
}
