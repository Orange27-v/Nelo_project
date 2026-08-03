'use client';

import { Bar, BarChart, CartesianGrid, LabelList, XAxis, YAxis } from 'recharts';

import {
  ChartConfig,
  ChartContainer,
  ChartTooltip,
  ChartTooltipContent,
} from '@/components/ui/chart';
import { naira } from '@/lib/format';

/**
 * Reward value by state.
 *
 * A bar chart rather than a pie: the question is "how much is in each state",
 * which is a magnitude comparison, and three slices of a circle are harder to
 * compare than three bars against a shared baseline.
 *
 * One series, so there is no legend — the title names it. The states are a
 * status encoding rather than an identity one, so they take the status colours
 * and are labelled directly instead of relying on hue.
 */
const config = {
  value: { label: 'Value' },
  pending: { label: 'Pending', color: 'var(--chart-4)' },
  cleared: { label: 'Cleared', color: 'var(--chart-1)' },
  forfeited: { label: 'Forfeited', color: 'var(--chart-5)' },
} satisfies ChartConfig;

export interface RewardBar {
  state: string;
  label: string;
  value: number;
  count: number;
  fill: string;
}

export function RewardsChart({ data }: { data: RewardBar[] }) {
  const empty = data.every((row) => row.value === 0);

  if (empty) {
    return (
      <div className="flex h-56 items-center justify-center text-sm text-muted-foreground">
        No rewards recorded yet.
      </div>
    );
  }

  return (
    <ChartContainer config={config} className="aspect-auto h-56 w-full">
      <BarChart data={data} layout="vertical" margin={{ left: 4, right: 56 }}>
        <CartesianGrid horizontal={false} strokeDasharray="0" className="stroke-border" />

        <YAxis
          dataKey="label"
          type="category"
          tickLine={false}
          axisLine={false}
          tickMargin={8}
          width={72}
          className="text-xs"
        />
        <XAxis dataKey="value" type="number" hide />

        <ChartTooltip
          cursor={false}
          content={
            <ChartTooltipContent
              hideLabel
              formatter={(value, _name, item) => (
                <span className="flex w-full justify-between gap-4">
                  <span>{item.payload.label}</span>
                  <span className="tabular font-medium">
                    {naira(Number(value))}
                    <span className="ml-1.5 text-muted-foreground">
                      ({item.payload.count})
                    </span>
                  </span>
                </span>
              )}
            />
          }
        />

        {/* Capped thickness with a rounded data-end; the leftover band is air
            rather than a fatter bar. */}
        <Bar dataKey="value" radius={[0, 4, 4, 0]} barSize={22}>
          {/* Labelled at the tip, so the value is readable without a tooltip
              and the states are told apart by text rather than by hue. */}
          <LabelList
            dataKey="value"
            position="right"
            offset={8}
            className="fill-foreground text-xs"
            formatter={(value) => naira(Number(value ?? 0))}
          />
        </Bar>
      </BarChart>
    </ChartContainer>
  );
}
