import React from 'react';
import Image from 'next/image';
import { REWARD_AMOUNT, CLEARANCE_DAYS, naira } from '@/lib/constants';

const RULES = [
  {
    title: 'Accepting a sync pays nothing',
    body: `It opens a ${CLEARANCE_DAYS}-day window. Nothing is credited at the moment you connect.`,
  },
  {
    title: 'The reward clears if the connection holds',
    body: `${naira(REWARD_AMOUNT)} becomes yours when the window closes with the connection still standing.`,
  },
  {
    title: 'Break it yourself and it is forfeited',
    body: 'Unsync inside the window and the reward is lost — and you are told the exact amount before you confirm.',
  },
  {
    title: 'If the business drops you, you still get paid',
    body: 'Only breaks you control cost you the reward. A business cannot take the connection and walk away for free.',
  },
  {
    title: 'Cleared money is never clawed back',
    body: 'Once it clears it is yours, even if you unsync the next day. There is no retroactive debit, ever.',
  },
  {
    title: 'One reward per business, ever',
    body: 'You earn from any given business once, across all time. Disconnecting and reconnecting earns nothing more.',
  },
] as const;

/**
 * The reward rule.
 *
 * This is the section that replaced the invented traction figures. Every line
 * here is a rule from `reference/relationship_rules.md` (R1–R6) and is stated
 * in the legal handbook linked from /terms — so it is all verifiable, which
 * the numbers it replaced were not.
 *
 * Full-bleed: the dark ground runs edge to edge rather than sitting in a
 * rounded card, so the section reads as its own chapter of the page. The copy
 * inside stays on the shared content width.
 */
export default function RewardRule(): React.JSX.Element {
  return (
    <section id="reward-rule" className="reveal bg-surface-3 text-white">
      <div
        className="mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8"
        style={{ paddingTop: 'var(--space-section)', paddingBottom: 'var(--space-section)' }}
      >
        <p className="text-eyebrow uppercase text-brand">The reward rule</p>

        <h2 className="mt-4 max-w-[22ch] text-h2 text-white text-balance">
          You are rewarded for a relationship that lasts — not for a phone number.
        </h2>

        <p className="mt-5 max-w-[52ch] text-body text-white/70">
          That distinction is the whole product, so it is built into the mechanics rather than the
          marketing. Six rules govern every reward on Nelo.
        </p>

        {/* Desktop only: the phone floats and the rules run around it. Below lg
            it is a plain block above the list. */}
        <div
          className="relative mt-10 lg:float-right lg:mt-0 lg:w-[420px] xl:w-[470px]"
          style={{
            /* The phone is an angled render, so the copy follows its left edge
               rather than a rectangle.
               A polygon, not `url()`: a shape image is drawn at its own
               intrinsic size anchored to the box's top-left and clipped — not
               scaled to fit — so a 749×966 render inside a 470px box would
               contribute only its mostly-empty top-left corner and the text
               would run straight over the phone. These percentages are traced
               from the artwork's alpha and scale with the box. Re-derive them
               if the render is ever swapped. Ignored below lg, where the
               element is not floated. */
            shapeOutside:
              'polygon(100% 0%, 49.8% 6.2%, 43.3% 12.5%, 39.7% 18.8%, 36.2% 25%, 32.7% 31.2%, 29.1% 37.5%, 25.6% 43.8%, 22% 50%, 18.6% 56.2%, 15.1% 62.5%, 11.6% 68.8%, 8% 75%, 4.5% 81.2%, 2.3% 87.5%, 8.8% 93.8%, 100% 100%)',
            shapeMargin: '28px',
          }}
        >
          <div
            aria-hidden="true"
            className="pointer-events-none absolute inset-0"
            style={{
              background:
                'radial-gradient(60% 50% at 55% 45%, rgb(1 174 102 / 0.20) 0%, transparent 70%)',
            }}
          />
          <Image
            src="/nelo_mockup_wallet.png"
            alt={`The Nelo wallet showing an available balance alongside ${naira(2375)} pending, clearing in ${CLEARANCE_DAYS} days.`}
            width={749}
            height={966}
            sizes="(max-width: 1024px) 90vw, 470px"
            className="relative mx-auto h-auto w-full max-w-[420px] lg:max-w-none"
          />
        </div>

        {/* Plain list-items rather than flex rows: a flex container establishes
            its own formatting context and would sit beside the float in a
            block, instead of letting the lines wrap around it. */}
        <ol className="mt-10 space-y-7 lg:mt-8">
          {RULES.map((rule, index) => (
            <li key={rule.title} className="relative pl-10">
              <span
                aria-hidden="true"
                className="absolute left-0 top-0.5 flex h-6 w-6 items-center justify-center rounded-full bg-brand/15 text-eyebrow font-semibold tabular-nums text-brand"
              >
                {index + 1}
              </span>
              <h3 className="text-body font-semibold text-white">{rule.title}</h3>
              <p className="mt-1.5 text-caption text-white/60">{rule.body}</p>
            </li>
          ))}
        </ol>

        <p className="mt-10 text-caption text-white/50 lg:clear-right">
          These rules are stated in full in our{' '}
          <a
            href="/terms"
            className="font-medium text-brand underline underline-offset-4 hover:text-white"
          >
            Terms &amp; Conditions
          </a>
          .
        </p>
      </div>
    </section>
  );
}
