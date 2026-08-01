'use client';

import React, { useCallback, useEffect, useRef, useState } from 'react';
import Image from 'next/image';

interface Screen {
  src: string;
  name: string;
  alt: string;
}

const SCREENS: Screen[] = [
  {
    src: '/screen-discover.png',
    name: 'Discover',
    alt: 'The Nelo Discover feed, listing nearby verified businesses by category.',
  },
  {
    src: '/screen-syncs.png',
    name: 'My Syncs',
    alt: 'The My Syncs screen, showing sync requests sent, received and accepted.',
  },
  {
    src: '/screen-wallet.png',
    name: 'Wallet',
    alt: 'The Nelo wallet, showing an available balance alongside rewards still pending.',
  },
  {
    src: '/screen-profile.png',
    name: 'Profile',
    alt: 'A Nelo member profile, showing sync totals, earnings and chosen interests.',
  },
];

/**
 * The four screens are laid out twice around a ring of eight positions, so a
 * phone sits in every slot from -2 to +2 (the twin of the centre screen fills
 * the far edge, exactly like the earlier slot-based version). Every advance
 * moves each phone one slot to the LEFT, and the ring means a phone leaving
 * the left edge re-enters from the right while off screen and invisible.
 */
const RING = SCREENS.length * 2; // 8 positions

/** Slow motion: a long glide with a long pause. */
const ADVANCE_MS = 6500;
const SLIDE_MS = 1800;

/** Depth falls off per step away from centre. */
const SCALE_STEP = 0.13;
const DROP_STEP = 22; // px each side phone sits lower than the one inside it
const TILT_DEG = 9; // side phones angle toward the centre, coverflow-style
const OPACITY = [1, 0.9, 0.62];

/**
 * Hero showcase — a coverflow of app screens in 3D iPhone bodies.
 *
 * Modelled on the reference layout: a row of phones, largest and frontmost in
 * the centre, each neighbour smaller, lower, further back and angled toward
 * the centre, with the outer pair clipped by the container edge.
 *
 * Phones are keyed by ring position, not by slot, so an advance really slides
 * every phone right-to-left with a slow ease-out — the earlier version kept
 * the slots still and swapped the artwork, which never animated.
 */
/** Signed slot relative to centre for a ring position: -3 … +4. */
function offsetOf(position: number, active: number): number {
  const raw = (((position - active) % RING) + RING) % RING;
  return raw > RING / 2 ? raw - RING : raw;
}

export default function HeroShowcase(): React.JSX.Element {
  /* `previous` rides along with every move so the wrap check below can be
     derived during render without touching refs. */
  const [{ active, previous }, setPosition] = useState({ active: 0, previous: 0 });
  const [paused, setPaused] = useState(false);
  const reducedMotion = useRef(false);

  useEffect(() => {
    reducedMotion.current = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (reducedMotion.current) setPaused(true);
  }, []);

  /** Jump to screen `next`, always travelling forward (right to left). */
  const go = useCallback((next: number) => {
    setPosition(({ active: current }) => ({
      active: current + ((next - (current % SCREENS.length) + SCREENS.length) % SCREENS.length),
      previous: current,
    }));
  }, []);

  useEffect(() => {
    if (paused) return;
    const timer = window.setInterval(
      () => setPosition(({ active: current }) => ({ active: current + 1, previous: current })),
      ADVANCE_MS,
    );
    return () => window.clearInterval(timer);
  }, [paused]);

  const activeScreen = active % SCREENS.length;

  return (
    <div
      className="relative w-full"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => !reducedMotion.current && setPaused(false)}
    >
      {/* Stage. The width cap plus overflow-hidden crops the outer pair, and
          the perspective is what gives the side phones their 3D turn. */}
      <div
        className="relative mx-auto flex h-[430px] max-w-[1360px] items-center justify-center overflow-hidden sm:h-[510px] lg:h-[580px] [--cf-gap:106%] sm:[--cf-gap:102%] lg:[--cf-gap:108%]"
        role="group"
        aria-roledescription="carousel"
        aria-label="Nelo app screens"
        onFocusCapture={() => setPaused(true)}
        onBlurCapture={() => !reducedMotion.current && setPaused(false)}
        style={{
          perspective: '1700px',
          /* Soften the crop so the outer phones fade out rather than meeting a
             hard vertical cut against the white page. */
          WebkitMaskImage:
            'linear-gradient(to right, transparent 0%, #000 12%, #000 88%, transparent 100%)',
          maskImage:
            'linear-gradient(to right, transparent 0%, #000 12%, #000 88%, transparent 100%)',
        }}
      >
        {Array.from({ length: RING }, (_, position) => {
          const screen = SCREENS[position % SCREENS.length];
          const offset = offsetOf(position, active);

          const depth = Math.abs(offset);
          const isCentre = offset === 0;
          const isVisible = depth <= 2;

          /* A phone wrapping from the far left to the far right jumps several
             slots at once. Both ends are off screen and transparent, but snap
             it anyway so nothing sweeps across behind the mask. */
          const wrapped = Math.abs(offset - offsetOf(position, previous)) > 3;

          return (
            <div
              key={position}
              className={`absolute w-[200px] will-change-transform sm:w-[238px] lg:w-[272px] ${
                wrapped ? 'transition-none' : 'transition-[transform,opacity] ease-out-expo'
              }`}
              style={{
                transitionDuration: wrapped ? undefined : `${SLIDE_MS}ms`,
                transform: `translateX(calc(var(--cf-gap) * ${offset})) translateY(${depth * DROP_STEP}px) rotateY(${offset * TILT_DEG}deg) scale(${1 - depth * SCALE_STEP})`,
                opacity: isVisible ? OPACITY[depth] : 0,
                zIndex: 10 - depth,
              }}
              aria-hidden={!isCentre}
            >
              <PhoneFrame>
                <Image
                  src={screen.src}
                  alt={isCentre ? screen.alt : ''}
                  width={780}
                  height={1688}
                  sizes="(max-width: 640px) 200px, (max-width: 1024px) 238px, 272px"
                  /* Centre phone is the LCP candidate; the rest are above the
                     fold too, so they load eagerly. Next dedupes the twin. */
                  priority={isCentre}
                  loading={isCentre ? undefined : 'eager'}
                  className="h-auto w-full"
                />
              </PhoneFrame>
            </div>
          );
        })}
      </div>

      {/* Controls */}
      <div className="mt-8 flex items-center justify-center gap-2.5">
        {SCREENS.map((screen, index) => {
          const isActive = index === activeScreen;
          return (
            <button
              key={screen.src}
              type="button"
              onClick={() => go(index)}
              aria-label={`Show ${screen.name}`}
              aria-current={isActive}
              className={`h-2 rounded-full transition-[width,background-color] duration-500 ease-out-expo ${
                isActive ? 'w-7 bg-brand-strong' : 'w-2 bg-line hover:bg-ink-3'
              }`}
            />
          );
        })}
      </div>

      {/* Announce the change for assistive tech without moving focus. */}
      <p className="sr-only" aria-live="polite">
        {SCREENS[activeScreen].name}
      </p>
    </div>
  );
}

/**
 * A 3D iPhone body around a flat screenshot: titanium rail, side buttons,
 * black bezel, dynamic island, and a soft glass glare.
 */
function PhoneFrame({ children }: { children: React.ReactNode }): React.JSX.Element {
  return (
    <div className="relative">
      {/* Side buttons, cut from the same metal as the rail. */}
      <div
        aria-hidden="true"
        className="absolute -left-[2.5px] top-[17%] h-[4%] w-[3px] rounded-l-full bg-gradient-to-b from-[#6a6f76] via-[#3a3e44] to-[#6a6f76]"
      />
      <div
        aria-hidden="true"
        className="absolute -left-[2.5px] top-[24%] h-[7%] w-[3px] rounded-l-full bg-gradient-to-b from-[#6a6f76] via-[#3a3e44] to-[#6a6f76]"
      />
      <div
        aria-hidden="true"
        className="absolute -left-[2.5px] top-[33%] h-[7%] w-[3px] rounded-l-full bg-gradient-to-b from-[#6a6f76] via-[#3a3e44] to-[#6a6f76]"
      />
      <div
        aria-hidden="true"
        className="absolute -right-[2.5px] top-[26%] h-[11%] w-[3px] rounded-r-full bg-gradient-to-b from-[#6a6f76] via-[#3a3e44] to-[#6a6f76]"
      />

      {/* Titanium rail. The diagonal gradient is what reads as machined metal. */}
      <div
        className="relative rounded-[2.1rem] p-[5px] shadow-[0_34px_70px_-20px_rgb(10_15_20_/_0.5)] sm:rounded-[2.4rem]"
        style={{
          background:
            'linear-gradient(150deg, #e8eaed 0%, #a9adb3 16%, #565b61 42%, #2a2d32 68%, #101215 100%)',
        }}
      >
        {/* Black bezel between the rail and the glass. */}
        <div className="rounded-[1.85rem] bg-black p-[4px] sm:rounded-[2.1rem]">
          <div className="relative overflow-hidden rounded-[1.6rem] sm:rounded-[1.85rem]">
            {children}

            {/* Dynamic island — the screenshots leave a gap for it. */}
            <div
              aria-hidden="true"
              className="absolute left-1/2 top-[1.5%] h-[3.2%] w-[30%] -translate-x-1/2 rounded-full bg-black"
            />

            {/* Glass glare, top-left to lower-right. */}
            <div
              aria-hidden="true"
              className="pointer-events-none absolute inset-0"
              style={{
                background:
                  'linear-gradient(115deg, rgb(255 255 255 / 0.14) 0%, rgb(255 255 255 / 0.04) 24%, transparent 42%)',
              }}
            />
          </div>
        </div>
      </div>
    </div>
  );
}
