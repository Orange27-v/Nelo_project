import React from 'react';
import { LinkButton } from '@/components/ui/Button';
import HeroShowcase from '@/components/HeroShowcase';
import { REWARD_AMOUNT, CLEARANCE_DAYS, naira } from '@/lib/constants';

/**
 * Hero — one headline, one promise, one product shot.
 *
 * The previous hero rotated four different H1s every five seconds, which meant
 * the page had no single statement of what it is, and the LCP element changed
 * under the reader.
 */
export default function HeroSection(): React.JSX.Element {
  return (
    <section className="relative overflow-hidden pt-32 pb-0 sm:pt-40">
      {/* Soft brand wash behind the headline. Decorative. */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-x-0 top-0 h-[560px]"
        style={{
          background:
            'radial-gradient(80% 60% at 50% 0%, var(--color-brand-tint) 0%, transparent 70%)',
        }}
      />

      <div className="relative mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8">
        {/* Wider than --container-measure so each headline phrase holds one
            line at desktop; the paragraph below has its own 54ch cap. */}
        <div className="mx-auto max-w-[920px] text-center">
          {/* Mobile gets a smaller, heavier headline; `sm:` hands it back to
              the display token. Every sub-property has to be restored by name,
              because `text-display` reads line-height, tracking and weight
              through --tw-* vars that the base utilities here would otherwise
              keep overriding at every width. */}
          <h1 className="text-[1.875rem] font-bold leading-[1.18] tracking-[-0.02em] text-ink text-balance sm:text-display sm:font-semibold sm:leading-[1.05] sm:tracking-[-0.03em]">
            Choose your connections.
            <br />
            <span className="text-brand-ink">Keep your rewards.</span>
          </h1>

          <p className="mx-auto mt-7 max-w-[54ch] text-body text-ink-2">
            Connect with local businesses you actually choose. Every connection that lasts is
            worth {naira(REWARD_AMOUNT)} — and nothing is shared without your say-so.
          </p>

          <div className="mt-9 flex flex-wrap items-center justify-center gap-3">
            <LinkButton href="/download" size="lg">
              Get the app
            </LinkButton>
            <LinkButton href="#for-users" variant="secondary" size="lg">
              See how it works
            </LinkButton>
          </div>

          <p className="mt-5 text-caption text-ink-3">
            Coming to Google Play. {naira(REWARD_AMOUNT)} clears once a connection has held for{' '}
            {CLEARANCE_DAYS} days.
          </p>
        </div>

      </div>

      {/* Product shot. Deliberately outside the content container so the outer
          phones are clipped by the viewport edge, as in the reference. */}
      <div className="relative mt-14 sm:mt-16">
        <HeroShowcase />
      </div>
    </section>
  );
}
