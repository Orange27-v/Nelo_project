import React from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { Award, ShieldCheck, Video, Lock, Wallet, SlidersHorizontal } from 'lucide-react';
import Navbar from '@/components/Navbar';
import Footer from '@/components/Footer';
import Section, { SectionHeader } from '@/components/ui/Section';
import Card from '@/components/ui/Card';
import RevealOnScroll from '@/components/RevealOnScroll';
import { LinkButton } from '@/components/ui/Button';
import { PLATFORMS, REWARD_AMOUNT, CLEARANCE_DAYS, naira } from '@/lib/constants';

const FEATURES = [
  {
    icon: SlidersHorizontal,
    title: 'Categories you choose',
    body: 'Pick the kinds of business you want to hear from. Anything outside your choices cannot reach you.',
  },
  {
    icon: ShieldCheck,
    title: 'Two-way sync',
    body: 'You and the business save each other at the same moment. No one-sided contact grab.',
  },
  {
    icon: Award,
    title: `${naira(REWARD_AMOUNT)} when a connection holds`,
    body: `Accepting pays nothing. The reward clears after ${CLEARANCE_DAYS} days if the connection is still standing.`,
  },
  {
    icon: Wallet,
    title: 'Withdraw to your bank',
    body: 'Cleared rewards go to any Nigerian bank account. Pending rewards are shown separately, never as spendable.',
  },
  {
    icon: Video,
    title: 'Status video updates',
    body: 'Short posts from businesses you have accepted. Connect straight from the video, or ignore it.',
  },
  {
    icon: Lock,
    title: 'Permission you can withdraw',
    body: 'Disconnect from any business whenever you like. Cleared rewards are never clawed back.',
  },
] as const;

/**
 * /download — release status and what the app does.
 *
 * This page previously simulated Apple App Store and Google Play listings with
 * a button that faked an install, alongside invented download counts, ratings
 * and testimonials. Nelo has no store listing yet, so the page now says so.
 */
export default function DownloadPage(): React.JSX.Element {
  return (
    <>
      <Navbar />

      <main id="main">
        {/* Release status */}
        <section className="relative overflow-hidden pt-32 pb-0 sm:pt-40">
          <div
            aria-hidden="true"
            className="pointer-events-none absolute inset-x-0 top-0 h-[520px]"
            style={{
              background:
                'radial-gradient(80% 60% at 50% 0%, var(--color-brand-tint) 0%, transparent 70%)',
            }}
          />

          <div className="relative mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8">
            <div className="mx-auto max-w-[var(--container-measure)] text-center">
              <h1 className="text-display text-ink text-balance">Nelo is launching soon.</h1>
              <p className="mx-auto mt-7 max-w-[52ch] text-body text-ink-2">
                We have not published to the app stores yet. Here is exactly where each platform
                stands — this page becomes the download link the day that changes.
              </p>
            </div>

            <div className="mx-auto mt-14 grid max-w-[860px] gap-5 sm:grid-cols-2">
              {PLATFORMS.map((platform) => (
                <Card key={platform.id}>
                  <div className="flex items-baseline justify-between gap-3">
                    <h2 className="text-h3 text-ink">{platform.name}</h2>
                    <span className="text-eyebrow uppercase text-ink-3">
                      {platform.requirement}
                    </span>
                  </div>

                  <p className="mt-4 inline-flex rounded-full bg-surface-2 px-3 py-1.5 text-caption font-semibold text-ink-2">
                    {platform.status}
                  </p>

                  <p className="mt-4 text-caption text-ink-2">{platform.detail}</p>

                  {platform.url ? (
                    <LinkButton href={platform.url} className="mt-6 w-full">
                      Download for {platform.name}
                    </LinkButton>
                  ) : (
                    <p className="mt-6 border-t border-line pt-5 text-caption text-ink-3">
                      No download link yet. Nothing on this page will install anything.
                    </p>
                  )}
                </Card>
              ))}
            </div>

            <div className="relative mx-auto mt-16 flex max-w-[210px] justify-center sm:max-w-[250px]">
              <Image
                src="/nelo_mockup_discover.png"
                alt="The Nelo app showing the Discover feed of nearby verified businesses."
                width={415}
                height={955}
                sizes="(max-width: 640px) 210px, 250px"
                priority
                className="h-auto w-full"
              />
            </div>
          </div>
        </section>

        {/* What the app does */}
        <Section tone="muted">
          <SectionHeader
            eyebrow="In the app"
            title="What you get when it lands."
            lede="A marketplace where businesses pay to build a relationship you agreed to — and where the reward depends on that relationship lasting."
          />

          <div className="mt-16 grid gap-6 md:grid-cols-2 lg:grid-cols-3">
            {FEATURES.map(({ icon: Icon, title, body }, index) => (
              <Card
                key={title}
                className="reveal"
                style={{ '--reveal-delay': `${index * 70}ms` } as React.CSSProperties}
              >
                <Icon className="h-6 w-6 text-brand-ink" aria-hidden="true" />
                <h3 className="mt-5 text-body font-semibold text-ink">{title}</h3>
                <p className="mt-2.5 text-caption text-ink-2">{body}</p>
              </Card>
            ))}
          </div>
        </Section>

        {/* Close */}
        <Section>
          <div className="mx-auto max-w-[var(--container-measure)] text-center">
            <h2 className="text-h2 text-ink text-balance">
              Worth understanding before you sign up.
            </h2>
            <p className="mx-auto mt-5 max-w-[52ch] text-body text-ink-2">
              The reward only clears if the connection holds for {CLEARANCE_DAYS} days, and each
              business rewards you once. We would rather you knew that now than discovered it in
              the wallet later.
            </p>
            <div className="mt-9 flex flex-wrap justify-center gap-3">
              <LinkButton href="/#reward-rule" size="lg">
                Read the reward rule
              </LinkButton>
              <LinkButton href="/terms" variant="secondary" size="lg">
                Terms &amp; Conditions
              </LinkButton>
            </div>
            <p className="mt-8 text-caption text-ink-3">
              Questions before launch?{' '}
              <Link
                href="/privacy"
                className="font-medium text-brand-ink underline underline-offset-4 hover:text-ink"
              >
                See how we handle your data
              </Link>
              .
            </p>
          </div>
        </Section>
      </main>

      <Footer />
      <RevealOnScroll />
    </>
  );
}
