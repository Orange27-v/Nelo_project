import React from 'react';
import { LinkButton } from '@/components/ui/Button';
import { PLATFORMS } from '@/lib/constants';

/**
 * Closing call to action.
 *
 * States availability plainly. Nelo has no published store listing yet, so
 * there is nothing here that pretends otherwise — the buttons this replaced
 * ran a fake install animation.
 */
export default function GetTheApp(): React.JSX.Element {
  return (
    <section
      className="bg-surface"
      style={{ paddingTop: 'var(--space-section)', paddingBottom: 'var(--space-section)' }}
    >
      <div className="mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8">
        <div className="reveal mx-auto max-w-[var(--container-measure)] text-center">
          <h2 className="text-h2 text-ink text-balance">Nelo is launching soon.</h2>
          <p className="mx-auto mt-5 max-w-[52ch] text-body text-ink-2">
            The Android build is in testing and will reach Google Play first. We will publish the
            link here the day it goes live.
          </p>

          <div className="mt-10 grid gap-4 sm:grid-cols-2">
            {PLATFORMS.map((platform) => (
              <div key={platform.id} className="rounded-card border border-line p-6 text-left">
                <p className="text-eyebrow uppercase text-ink-3">{platform.name}</p>
                <p className="mt-2 text-body font-semibold text-ink">{platform.status}</p>
                <p className="mt-2 text-caption text-ink-2">{platform.detail}</p>
                <p className="mt-4 text-caption text-ink-3">{platform.requirement}</p>
              </div>
            ))}
          </div>

          <div className="mt-10">
            <LinkButton href="/download" size="lg">
              See release details
            </LinkButton>
          </div>
        </div>
      </div>
    </section>
  );
}
