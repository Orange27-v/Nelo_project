import React from 'react';
import Link from 'next/link';

type Variant = 'primary' | 'secondary' | 'quiet' | 'inverse';
type Size = 'md' | 'lg';

const BASE =
  'inline-flex items-center justify-center gap-2 rounded-full font-semibold ' +
  'transition-[transform,background-color,border-color,color] duration-200 ' +
  'disabled:opacity-50 disabled:pointer-events-none whitespace-nowrap';

const VARIANTS: Record<Variant, string> = {
  /* #017A48 rather than #01AE66 — the brand green is only 2.93:1 under white text. */
  primary: 'bg-brand-strong text-white hover:bg-brand-ink active:scale-[0.98]',
  secondary:
    'bg-surface text-ink border border-line hover:border-ink-3 hover:bg-surface-2 active:scale-[0.98]',
  quiet: 'bg-transparent text-brand-ink hover:text-ink',
  inverse: 'bg-white text-ink hover:bg-surface-2 active:scale-[0.98]',
};

const SIZES: Record<Size, string> = {
  md: 'text-caption px-5 py-2.5',
  lg: 'text-body px-7 py-3.5',
};

interface StyleProps {
  variant?: Variant;
  size?: Size;
  className?: string;
}

function classesFor({ variant = 'primary', size = 'md', className = '' }: StyleProps): string {
  return `${BASE} ${VARIANTS[variant]} ${SIZES[size]} ${className}`.trim();
}

type ButtonProps = StyleProps &
  Omit<React.ButtonHTMLAttributes<HTMLButtonElement>, 'className'>;

type LinkButtonProps = StyleProps &
  Omit<React.AnchorHTMLAttributes<HTMLAnchorElement>, 'className' | 'href'> & {
    href: string;
  };

/**
 * The single button in the system. Replaces the hand-applied `pill-btn-dark` /
 * `pill-btn-lime` / `pill-btn-outline` classes, which had drifted into ~20 call
 * sites each carrying its own size overrides.
 */
export default function Button({
  variant,
  size,
  className,
  type = 'button',
  ...rest
}: ButtonProps): React.JSX.Element {
  return <button type={type} className={classesFor({ variant, size, className })} {...rest} />;
}

/** Same styling, rendered as a link. Use for navigation rather than actions. */
export function LinkButton({
  variant,
  size,
  className,
  href,
  ...rest
}: LinkButtonProps): React.JSX.Element {
  return <Link href={href} className={classesFor({ variant, size, className })} {...rest} />;
}
