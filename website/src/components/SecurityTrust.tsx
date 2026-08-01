import React from 'react';
import Image from 'next/image';
import { Smartphone, Handshake, Lock, Undo2 } from 'lucide-react';
import Section, { SectionHeader } from '@/components/ui/Section';
import { CLEARANCE_DAYS } from '@/lib/constants';

const GUARANTEES = [
  {
    icon: Smartphone,
    title: 'Every account is phone-verified',
    body: 'Members authenticate with a one-time code before they can join the marketplace, so a connection is always to a real, active line.',
  },
  {
    icon: Handshake,
    title: 'Consent runs both ways',
    body: 'You and the business save each other at the same moment. Neither side receives details the other has not agreed to share.',
  },
  {
    icon: Lock,
    title: 'Your details are never sold',
    body: 'Contact details go to businesses you have accepted, and nowhere else. There is no list, and no third-party buyer.',
  },
  {
    icon: Undo2,
    title: 'You can withdraw permission',
    body: `Disconnect from any business at any time. Inside the ${CLEARANCE_DAYS}-day window you will be told exactly what the reward costs you before you confirm.`,
  },
] as const;

/** Trust and consent. */
export default function SecurityTrust(): React.JSX.Element {
  return (
    <Section id="trust" tone="muted">
      <div className="grid items-center gap-14 lg:grid-cols-[1.1fr_0.9fr] lg:gap-20">
        <div>
          <SectionHeader
            align="left"
            eyebrow="Trust"
            title="Consent is the product, so it is not a setting you have to find."
            lede="Nelo only works if people believe the permission is real. These are the guarantees that make it so."
          />

          <div className="mt-12 grid gap-8 sm:grid-cols-2">
            {GUARANTEES.map(({ icon: Icon, title, body }, index) => (
              <div
                key={title}
                className="reveal"
                style={{ '--reveal-delay': `${index * 80}ms` } as React.CSSProperties}
              >
                <Icon className="h-6 w-6 text-brand-ink" aria-hidden="true" />
                <h3 className="mt-4 text-body font-semibold text-ink">{title}</h3>
                <p className="mt-2 text-caption text-ink-2">{body}</p>
              </div>
            ))}
          </div>
        </div>

        <div className="mx-auto w-full max-w-[300px] lg:max-w-[340px]">
          <Image
            src="/nelo_mockup_profile.png"
            alt="The Nelo profile screen showing sync activity and the interest categories a member has chosen."
            width={458}
            height={978}
            sizes="(max-width: 1024px) 300px, 340px"
            className="h-auto w-full"
          />
        </div>
      </div>
    </Section>
  );
}
