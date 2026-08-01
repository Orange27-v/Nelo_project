import React from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { NAV_LINKS, LEGAL_LINKS, REWARD_AMOUNT, naira } from '@/lib/constants';

/** Footer — brand, navigation, legal. */
export default function Footer(): React.JSX.Element {
  return (
    <footer className="border-t border-line bg-surface-2">
      <div className="mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8">
        <div className="grid gap-12 py-16 sm:grid-cols-2 lg:grid-cols-4">
          <div className="lg:col-span-2">
            <Link href="/" className="inline-flex items-center gap-2.5" aria-label="Nelo Marketplace, home">
              <Image src="/logo.svg" alt="" width={28} height={28} className="h-7 w-7" />
              <span className="text-lg font-semibold tracking-tight text-ink">Nelo</span>
            </Link>
            <p className="mt-5 max-w-[38ch] text-caption text-ink-2">
              A marketplace built on permission. {naira(REWARD_AMOUNT)} for every connection that
              holds — never a price per phone number.
            </p>
          </div>

          <nav aria-label="Footer">
            <h2 className="text-eyebrow uppercase text-ink-3">Platform</h2>
            <ul className="mt-5 space-y-3">
              {NAV_LINKS.map((link) => (
                <li key={link.href}>
                  <Link
                    href={link.href}
                    className="text-caption text-ink-2 transition-[color,background-color,border-color] hover:text-ink"
                  >
                    {link.label}
                  </Link>
                </li>
              ))}
              <li>
                <Link
                  href="/download"
                  className="text-caption text-ink-2 transition-[color,background-color,border-color] hover:text-ink"
                >
                  Get the app
                </Link>
              </li>
            </ul>
          </nav>

          <nav aria-label="Legal">
            <h2 className="text-eyebrow uppercase text-ink-3">Legal</h2>
            <ul className="mt-5 space-y-3">
              {LEGAL_LINKS.map((link) => (
                <li key={link.href}>
                  <Link
                    href={link.href}
                    className="text-caption text-ink-2 transition-[color,background-color,border-color] hover:text-ink"
                  >
                    {link.label}
                  </Link>
                </li>
              ))}
            </ul>
          </nav>
        </div>

        <div className="flex flex-col items-start justify-between gap-3 border-t border-line py-7 sm:flex-row sm:items-center">
          <p className="text-caption text-ink-3">
            © {new Date().getFullYear()} Nelo Technologies Ltd. All rights reserved.
          </p>
          <p className="text-caption text-ink-3">Coming to Google Play.</p>
        </div>
      </div>
    </footer>
  );
}
