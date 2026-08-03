import Image from 'next/image';

import { cn } from '@/lib/utils';

/** The intrinsic size of reference/website_logo.svg. */
const WIDTH = 261;
const HEIGHT = 279;

/**
 * The Nelo mark.
 *
 * `unoptimized` because the source is an SVG: putting it through the image
 * optimiser would need `dangerouslyAllowSVG`, and there is nothing to gain
 * from optimising a vector that is already a few kilobytes.
 *
 * The mark is slightly taller than it is wide, so width is derived from the
 * requested height rather than assumed square — passing both as the same
 * number stretches it and Next warns about exactly that.
 */
export function Logo({ className, size = 32 }: { className?: string; size?: number }) {
  return (
    <Image
      src="/logo.svg"
      alt=""
      width={Math.round((size * WIDTH) / HEIGHT)}
      height={size}
      unoptimized
      priority
      className={cn('object-contain', className)}
    />
  );
}
