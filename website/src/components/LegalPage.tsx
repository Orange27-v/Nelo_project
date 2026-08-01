import React from 'react';
import Link from 'next/link';
import { ArrowLeft } from 'lucide-react';
import Navbar from '@/components/Navbar';
import Footer from '@/components/Footer';

interface LegalPageProps {
  title: string;
  eyebrow: string;
  meta: string[];
  children: React.ReactNode;
}

/**
 * Shell for /privacy and /terms.
 *
 * The body of both pages is the legal handbook text
 * (`nelo/assets/legal/term_policies_conditions.md`) and is not edited here —
 * this only supplies the frame, the type scale, and a readable measure.
 */
export default function LegalPage({
  title,
  eyebrow,
  meta,
  children,
}: LegalPageProps): React.JSX.Element {
  return (
    <>
      <Navbar />

      <main id="main" className="bg-surface pt-32 pb-24 sm:pt-40">
        <div className="mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8">
          <Link
            href="/"
            className="inline-flex items-center gap-2 text-caption font-medium text-ink-2 transition-[color,background-color,border-color] hover:text-ink"
          >
            <ArrowLeft className="h-4 w-4" aria-hidden="true" />
            Back to Nelo
          </Link>

          <header className="mt-10 border-b border-line pb-10">
            <p className="text-eyebrow uppercase text-brand-ink">{eyebrow}</p>
            <h1 className="mt-4 text-h2 text-ink">{title}</h1>
            <p className="mt-4 text-caption text-ink-3">{meta.join(' · ')}</p>
          </header>

          {/* ~72ch measure — the previous layout ran legal text the full 1480px */}
          <div className="legal mt-14 max-w-[72ch]">{children}</div>
        </div>
      </main>

      <Footer />
    </>
  );
}
