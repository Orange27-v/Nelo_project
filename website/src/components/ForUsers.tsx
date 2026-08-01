import React from 'react';
import Image from 'next/image';
import { SlidersHorizontal, Handshake, Wallet } from 'lucide-react';
import Section, { SectionHeader } from '@/components/ui/Section';
import Card from '@/components/ui/Card';
import { REWARD_AMOUNT, CLEARANCE_DAYS, naira } from '@/lib/constants';

const OFFERINGS = [
  {
    icon: SlidersHorizontal,
    title: 'You pick the categories',
    body: 'Choose what you actually care about — fashion, food, electronics, services. A business outside your choices cannot reach you at all.',
  },
  {
    icon: Handshake,
    title: 'Nothing is shared until you accept',
    body: 'You and the business save each other at the same moment, and never before. No one-sided contact grab, and no list of numbers changing hands.',
  },
  {
    icon: Wallet,
    title: `${naira(REWARD_AMOUNT)} per connection that holds`,
    body: `Accepting pays nothing. The reward clears after ${CLEARANCE_DAYS} days if the connection is still standing, then it is yours to withdraw to any Nigerian bank.`,
  },
] as const;

/**
 * For users — the customer side, mirroring ForBusinesses.
 *
 * Replaces the earlier "How it works" section: same three beats, restructured
 * so the two audiences read as a matched pair under one nav dropdown.
 */
export default function ForUsers(): React.JSX.Element {
  return (
    <Section id="for-users" tone="muted">
      <SectionHeader
        eyebrow="For users"
        title="Only the businesses you said yes to."
        lede="Nelo is a marketplace of permission. You decide who is allowed to reach you, you are rewarded when a connection lasts, and you can withdraw that permission at any time."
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

      {/* The businesses section closes on the calculator; this one closes on
          the screen where a customer sees their own syncs. */}
      <div className="reveal mx-auto mt-16 w-full max-w-[300px] lg:max-w-[330px]">
        <Image
          src="/nelo_mockup_syncs.png"
          alt="The Nelo app showing sent, received and accepted sync requests."
          width={452}
          height={927}
          sizes="(max-width: 1024px) 300px, 330px"
          className="h-auto w-full"
        />
      </div>
    </Section>
  );
}
