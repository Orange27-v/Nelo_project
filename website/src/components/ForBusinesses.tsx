import React from 'react';
import { Target, Video, BadgeCheck } from 'lucide-react';
import Section, { SectionHeader } from '@/components/ui/Section';
import Card from '@/components/ui/Card';
import ConnectionCalculator from '@/components/ConnectionCalculator';
import { BUSINESS_COST_PER_CONNECTION, REWARD_AMOUNT, BUSINESS_PLATFORM_FEE, naira } from '@/lib/constants';

const OFFERINGS = [
  {
    icon: Target,
    title: `${naira(BUSINESS_COST_PER_CONNECTION)} per connection`,
    body: `No subscription. ${naira(REWARD_AMOUNT)} goes to the customer, ${naira(BUSINESS_PLATFORM_FEE)} is the platform fee. Target by location and category.`,
  },
  {
    icon: Video,
    title: 'Status video ads',
    body: 'Post short video updates that appear in the feeds of customers who chose your category. Free posts run for an hour; boosted posts stay pinned for 24.',
  },
  {
    icon: BadgeCheck,
    title: 'Verification badges',
    body: 'A standard badge is free. Pro and Enterprise tiers add priority placement in Discover and a clearer signal of legitimacy.',
  },
] as const;

/** For businesses — the paying side, and the corrected calculator. */
export default function ForBusinesses(): React.JSX.Element {
  return (
    <Section id="for-businesses" tone="muted">
      <SectionHeader
        eyebrow="For businesses"
        title="Reach people who asked to hear from you."
        lede="Every contact you gain on Nelo chose your category and accepted your request. That is a smaller list than a bought one, and a far better one."
      />

      <div className="mt-16 grid gap-6 md:grid-cols-3">
        {OFFERINGS.map(({ icon: Icon, title, body }, index) => (
          <Card
            key={title}
            className="reveal"
            style={{ '--reveal-delay': `${index * 90}ms` } as React.CSSProperties}
          >
            <Icon className="h-6 w-6 text-brand-ink" aria-hidden="true" />
            <h3 className="mt-5 text-h3 text-ink">{title}</h3>
            <p className="mt-2.5 text-caption text-ink-2">{body}</p>
          </Card>
        ))}
      </div>

      <div className="mx-auto max-w-[860px]">
        <ConnectionCalculator />
      </div>
    </Section>
  );
}
