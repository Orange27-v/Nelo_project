import React from 'react';

type Tone = 'surface' | 'muted';

interface SectionProps {
  id?: string;
  tone?: Tone;
  className?: string;
  children: React.ReactNode;
}

const TONES: Record<Tone, string> = {
  surface: 'bg-surface',
  muted: 'bg-surface-2',
};

/**
 * Section rhythm and content width in one place.
 *
 * Sections alternate between two tones only. The previous page ran lime →
 * slate-950 → slate-100 → #060B14 → slate-50 → #070C14, which read as six
 * different sites stitched together.
 */
export default function Section({
  id,
  tone = 'surface',
  className = '',
  children,
}: SectionProps): React.JSX.Element {
  return (
    <section
      id={id}
      className={`${TONES[tone]} ${className}`}
      style={{ paddingTop: 'var(--space-section)', paddingBottom: 'var(--space-section)' }}
    >
      <div className="mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8">
        {children}
      </div>
    </section>
  );
}

interface SectionHeaderProps {
  eyebrow?: string;
  title: React.ReactNode;
  lede?: React.ReactNode;
  align?: 'left' | 'center';
  className?: string;
}

/** The heading block shared by every section: eyebrow, h2, and an optional lede. */
export function SectionHeader({
  eyebrow,
  title,
  lede,
  align = 'center',
  className = '',
}: SectionHeaderProps): React.JSX.Element {
  const isCentered = align === 'center';
  return (
    <div
      className={`reveal ${isCentered ? 'mx-auto text-center' : 'text-left'} max-w-[var(--container-measure)] ${className}`}
    >
      {eyebrow && (
        <p className="text-eyebrow uppercase text-brand-ink mb-4">{eyebrow}</p>
      )}
      <h2 className="text-h2 text-ink text-balance">{title}</h2>
      {lede && (
        <p className={`text-body text-ink-2 mt-5 ${isCentered ? 'mx-auto' : ''} max-w-[60ch]`}>
          {lede}
        </p>
      )}
    </div>
  );
}
