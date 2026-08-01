'use client';

import { useEffect } from 'react';

/** Nothing stays hidden longer than this, whatever else goes wrong. */
const FAILSAFE_MS = 4000;

/**
 * Reveals elements marked `className="reveal"` as they scroll into view.
 *
 * Mounted once per page. Being document-wide means the sections themselves stay
 * server components — they only need the class, not a hook — so this is the
 * only JavaScript the animation costs.
 *
 * The animation is strictly an enhancement, and it is built so that content
 * cannot end up permanently invisible:
 *
 *  - The server sends no hiding at all. This effect sets `data-reveal` on
 *    <html>, and only then does the CSS hide `.reveal`. No script, no hiding.
 *  - Everything already on screen is revealed synchronously, so nothing that
 *    was visible flashes away.
 *  - Rect checks on a passive scroll listener, not an IntersectionObserver: a
 *    missed observer callback would strand an element at `opacity: 0`.
 *  - A timer reveals anything still hidden after four seconds, so even a
 *    browser that never fires scroll events shows the whole page.
 *
 * `prefers-reduced-motion` skips all of it and reveals everything at once.
 */
export default function RevealOnScroll(): null {
  useEffect(() => {
    const targets = Array.from(document.querySelectorAll<HTMLElement>('.reveal'));
    if (targets.length === 0) return;

    const root = document.documentElement;
    const reveal = (el: HTMLElement) => el.setAttribute('data-revealed', 'true');

    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      targets.forEach(reveal);
      return;
    }

    // From here on the CSS is allowed to hide un-revealed elements.
    root.setAttribute('data-reveal', '');

    let remaining = targets;
    let frame = 0;
    let failsafe = 0;

    const teardown = (): void => {
      window.removeEventListener('scroll', schedule);
      window.removeEventListener('resize', schedule);
      if (frame) cancelAnimationFrame(frame);
      if (failsafe) clearTimeout(failsafe);
    };

    const check = (): void => {
      frame = 0;
      const limit = window.innerHeight * 0.92;
      const next: HTMLElement[] = [];
      for (const el of remaining) {
        if (el.getBoundingClientRect().top < limit) reveal(el);
        else next.push(el);
      }
      remaining = next;
      if (remaining.length === 0) teardown();
    };

    function schedule(): void {
      if (frame) return;
      frame = requestAnimationFrame(check);
    }

    check();
    window.addEventListener('scroll', schedule, { passive: true });
    window.addEventListener('resize', schedule, { passive: true });
    failsafe = window.setTimeout(() => {
      remaining.forEach(reveal);
      remaining = [];
      teardown();
    }, FAILSAFE_MS);

    return teardown;
  }, []);

  return null;
}
