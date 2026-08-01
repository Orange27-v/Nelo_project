'use client';

import React, { useState } from 'react';
import { Play, Clock, Zap } from 'lucide-react';
import Section, { SectionHeader } from '@/components/ui/Section';

/** Illustrative examples of what a merchant status post looks like. */
const EXAMPLES = [
  {
    id: 'fashion',
    business: 'Luxe Couture Lagos',
    category: 'Fashion',
    caption: 'New Ankara designs, tailored in 24 hours.',
    duration: 'Pinned for 24 hours',
  },
  {
    id: 'beauty',
    business: 'Glow Up Hair Clinic',
    category: 'Hair & beauty',
    caption: 'Raw virgin wigs — new stock just landed.',
    duration: 'Pinned for 24 hours',
  },
  {
    id: 'tech',
    business: 'TechVault Gadgets',
    category: 'Electronics',
    caption: 'Refurbished iPhones with a one-year warranty.',
    duration: 'Free post — 1 hour',
  },
] as const;

/**
 * Status video ads.
 *
 * The version this replaces carried four unrelated accent colours and a row of
 * invented platform metrics. The examples below are labelled as examples and
 * claim nothing about volume or engagement.
 */
export default function StatusAds(): React.JSX.Element {
  const [activeIndex, setActiveIndex] = useState<number>(0);
  const active = EXAMPLES[activeIndex];

  return (
    <Section id="status-ads">
      <SectionHeader
        eyebrow="Status video ads"
        title="Short video updates, shown only to people who opted in."
        lede="Merchants post a status; it appears in the feeds of the customers who chose their category. Viewers can connect straight from the video."
      />

      <div className="mt-16 grid items-center gap-12 lg:grid-cols-2 lg:gap-16">
        {/* Phone */}
        <div className="mx-auto w-full max-w-[300px]">
          <div className="overflow-hidden rounded-panel border border-line-dark bg-surface-3 shadow-2">
            <div className="flex items-center justify-between px-5 pb-3 pt-4">
              <span className="text-eyebrow font-semibold text-white">Nelo</span>
              <span className="flex items-center gap-1.5 text-eyebrow text-white/50">
                <Clock className="h-3.5 w-3.5" aria-hidden="true" />
                {active.duration}
              </span>
            </div>

            <div
              className="relative flex h-[380px] flex-col justify-end p-5"
              style={{
                background:
                  'linear-gradient(160deg, rgb(1 174 102 / 0.28) 0%, #0A0F14 65%)',
              }}
            >
              <div className="absolute inset-0 flex items-center justify-center" aria-hidden="true">
                <span className="flex h-14 w-14 items-center justify-center rounded-full border border-brand/40 bg-brand/20">
                  <Play className="h-5 w-5 fill-current text-brand" />
                </span>
              </div>

              <div className="relative space-y-3">
                <div>
                  <p className="text-body font-semibold text-white">{active.business}</p>
                  <p className="mt-1 text-caption text-white/60">{active.caption}</p>
                </div>
                <span className="flex w-full items-center justify-center gap-2 rounded-control bg-brand py-3 text-caption font-semibold text-ink">
                  <Zap className="h-4 w-4" aria-hidden="true" />
                  Connect
                </span>
              </div>
            </div>
          </div>
        </div>

        {/* Example switcher */}
        <div>
          <p className="text-eyebrow uppercase text-ink-3">Example posts</p>
          <ul className="mt-4 space-y-3">
            {EXAMPLES.map((example, index) => {
              const isActive = index === activeIndex;
              return (
                <li key={example.id}>
                  <button
                    type="button"
                    onClick={() => setActiveIndex(index)}
                    aria-pressed={isActive}
                    className={`w-full rounded-card border p-5 text-left transition-[color,background-color,border-color] ${
                      isActive
                        ? 'border-brand bg-brand-tint'
                        : 'border-line bg-surface hover:border-ink-3'
                    }`}
                  >
                    <span className="block text-body font-semibold text-ink">
                      {example.business}
                    </span>
                    <span className="mt-1 block text-caption text-ink-2">{example.category}</span>
                  </button>
                </li>
              );
            })}
          </ul>

          <p className="mt-8 max-w-[52ch] text-caption text-ink-3">
            A free post stays up for an hour. Boosting keeps it pinned to the top of the feed for
            24 hours. Either way, it only reaches customers who chose that category.
          </p>
        </div>
      </div>
    </Section>
  );
}
