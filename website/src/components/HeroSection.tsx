'use client';

import React, { useState, useEffect, useRef, useCallback } from 'react';
import Image from 'next/image';
import { ArrowRight, ShieldCheck, Sparkles, CheckCircle2, Star } from 'lucide-react';

interface HeroSectionProps {
  activeMode?: 'customer' | 'business';
  onOpenDownloadModal: () => void;
}

interface HeroSlide {
  id: number;
  pillTag: string;
  headlineTitle: string;
  headlineHighlight: string;
  description: string;
  imageUrl: string;
  screenTitle: string;
  category: string;
  rewardTag: string;
}

/** 4 slides with clean, minimal, non-crowded copy matching the 4 app mockup screenshots */
const HERO_SLIDES: HeroSlide[] = [
  {
    id: 1,
    pillTag: 'Permission-Based Marketplace',
    headlineTitle: 'Discover verified local',
    headlineHighlight: 'African businesses',
    description: 'Browse active local merchants across fashion, electronics, food, and logistics. Stay updated with real-time merchant status posts with 100% 2-way consent.',
    imageUrl: '/nelo_mockup_discover.png',
    screenTitle: 'Discover Feed',
    category: 'Business Directory',
    rewardTag: 'Consented Exchange',
  },
  {
    id: 2,
    pillTag: '2-Way Mutual Sync',
    headlineTitle: 'Build retained &',
    headlineHighlight: 'consented connections',
    description: 'Manage your sent, received, and accepted sync requests seamlessly. Save contact details mutually with verified phone security — zero unwanted spam.',
    imageUrl: '/nelo_mockup_syncs.png',
    screenTitle: 'My Syncs',
    category: 'Contact Exchange',
    rewardTag: '+₦25 / Connection',
  },
  {
    id: 3,
    pillTag: 'Instant Bank Payouts',
    headlineTitle: 'Earn instant cash &',
    headlineHighlight: 'withdraw to any bank',
    description: 'Watch your earnings clear in real time as your customer connections hold. Withdraw your balance directly to any Nigerian bank in seconds with 0 fees.',
    imageUrl: '/nelo_mockup_wallet.png',
    screenTitle: 'NELO Wallet',
    category: 'Instant Payouts',
    rewardTag: '₦18,450.00 Balance',
  },
  {
    id: 4,
    pillTag: 'Verified Member Profile',
    headlineTitle: 'Track your total syncs,',
    headlineHighlight: 'earnings & profile',
    description: 'Monitor your activity stats, total earnings, active sync history, and personal interest filters with full control over which categories you connect with.',
    imageUrl: '/nelo_mockup_profile.png',
    screenTitle: 'Member Profile',
    category: 'OTP Verified',
    rewardTag: '42 Active Syncs',
  },
];

const SLIDE_DURATION_MS = 5000;
const TRANSITION_MS = 750;

/**
 * HeroSection Component.
 * Clean, modern, un-crowded side-by-side split layout:
 *  - LEFT: Minimal pill badge, clean headline, concise description, CTAs, sleek slide indicators.
 *  - RIGHT: Phone mockup viewport with zoom-out transition.
 */
export default function HeroSection({ activeMode = 'customer', onOpenDownloadModal }: HeroSectionProps): React.JSX.Element {
  const [currentIndex, setCurrentIndex] = useState<number>(0);
  const [prevIndex, setPrevIndex]       = useState<number | null>(null);
  const [animatingKey, setAnimatingKey] = useState<number>(0);
  const timerRef = useRef<ReturnType<typeof setInterval> | null>(null);

  /** Trigger slide change to target index */
  const changeSlide = useCallback((targetIndex: number) => {
    setPrevIndex(currentIndex);
    setCurrentIndex(targetIndex);
    setAnimatingKey((k) => k + 1);
  }, [currentIndex]);

  /** Clear prevIndex after transition completes */
  useEffect(() => {
    if (prevIndex !== null) {
      const cleanupTimer = setTimeout(() => {
        setPrevIndex(null);
      }, TRANSITION_MS);
      return () => clearTimeout(cleanupTimer);
    }
  }, [animatingKey, prevIndex]);

  /** Continuous auto-rotation every 5 seconds */
  const startRotationTimer = useCallback(() => {
    if (timerRef.current) clearInterval(timerRef.current);
    timerRef.current = setInterval(() => {
      setCurrentIndex((curr) => {
        const next = (curr + 1) % HERO_SLIDES.length;
        setPrevIndex(curr);
        setAnimatingKey((k) => k + 1);
        return next;
      });
    }, SLIDE_DURATION_MS);
  }, []);

  useEffect(() => {
    startRotationTimer();
    return () => {
      if (timerRef.current) clearInterval(timerRef.current);
    };
  }, [startRotationTimer]);

  /** Manual slide selection */
  const handleSelectSlide = (index: number): void => {
    if (index === currentIndex) return;
    changeSlide(index);
    startRotationTimer();
  };

  const currentSlide = HERO_SLIDES[currentIndex];
  const prevSlide    = prevIndex !== null ? HERO_SLIDES[prevIndex] : null;

  return (
    <section className="lime-hero-bg pt-[74px] sm:pt-28 lg:pt-32 pb-16 sm:pb-24 overflow-hidden">
      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12 relative z-10">

        {/* ── 1. MAIN SPLIT SIDE-BY-SIDE HERO LAYOUT ── */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-14 items-center mb-16 sm:mb-20">

          {/* ── LEFT COLUMN: UN-CROWDED CONTEXTUAL TEXT ── */}
          <div className="lg:col-span-7 space-y-6 sm:space-y-7 text-center lg:text-left">

            {/* Slide Content Wrapper with Text Animation */}
            <div key={`text-${animatingKey}-${currentSlide.id}`} className="hero-text-enter space-y-4 sm:space-y-5">
              
              {/* Pill Tagline Badge */}
              <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-slate-950/10 border border-slate-950/15 backdrop-blur-sm max-w-full">
                <Sparkles className="w-3.5 h-3.5 text-slate-950 shrink-0" />
                <span className="text-[11px] sm:text-xs font-bold text-slate-950 tracking-wide uppercase truncate">
                  {currentSlide.pillTag}
                </span>
              </div>

              {/* Clean, Un-crowded Headline */}
              <h1 className="text-3xl sm:text-5xl lg:text-5xl xl:text-6xl font-black text-slate-950 tracking-tight leading-[1.12]">
                {currentSlide.headlineTitle}{' '}
                <span className="relative inline-block text-slate-950">
                  {currentSlide.headlineHighlight}
                  <span className="absolute bottom-1.5 left-0 right-0 h-2.5 sm:h-3 bg-slate-950/10 -z-10 rounded-full"></span>
                </span>
              </h1>

              {/* Subtitle Description */}
              <p className="text-sm sm:text-base lg:text-lg text-slate-900/80 max-w-xl mx-auto lg:mx-0 font-medium leading-relaxed">
                {currentSlide.description}
              </p>
            </div>

            {/* Action Buttons */}
            <div className="pt-1 flex flex-wrap items-center justify-center lg:justify-start gap-3 sm:gap-4">
              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark text-xs sm:text-sm px-6 py-3.5"
              >
                <span>App Store &amp; Play Store Apps</span>
                <ArrowRight className="w-4 h-4 text-lime-400" />
              </button>

              <a
                href="#how-it-works"
                className="pill-btn-outline text-xs sm:text-sm px-6 py-3.5"
              >
                <span>How Connecting Works</span>
              </a>
            </div>

            {/* Trust Highlights */}
            <div className="pt-1 flex flex-wrap items-center justify-center lg:justify-start gap-4 sm:gap-6 text-xs font-semibold text-slate-900/80">
              <div className="flex items-center gap-1.5">
                <CheckCircle2 className="w-4 h-4 text-emerald-800 shrink-0" />
                <span>Instant Bank Payouts</span>
              </div>
              <div className="flex items-center gap-1.5">
                <CheckCircle2 className="w-4 h-4 text-emerald-800 shrink-0" />
                <span>Verified Mobile Security</span>
              </div>
              <div className="flex items-center gap-1.5">
                <CheckCircle2 className="w-4 h-4 text-emerald-800 shrink-0" />
                <span>100% Consented Exchange</span>
              </div>
            </div>

            {/* Sleek Minimalist Slide Indicators */}
            <div className="pt-3 flex justify-center lg:justify-start items-center gap-2">
              {HERO_SLIDES.map((slide, index) => (
                <button
                  key={slide.id}
                  type="button"
                  onClick={() => handleSelectSlide(index)}
                  aria-label={`Go to slide ${slide.id}: ${slide.screenTitle}`}
                  className={`group flex items-center gap-2 py-1.5 px-3 rounded-full transition-all text-xs font-extrabold ${
                    currentIndex === index
                      ? 'bg-slate-950 text-white shadow-sm'
                      : 'bg-white/60 text-slate-700 hover:bg-white border border-slate-950/10'
                  }`}
                >
                  <span className={`w-2 h-2 rounded-full transition-all ${currentIndex === index ? 'bg-lime-400 scale-125' : 'bg-slate-400'}`} />
                  <span className="hidden sm:inline">{slide.screenTitle}</span>
                  <span className="sm:hidden">{slide.id}</span>
                </button>
              ))}
            </div>

          </div>

          {/* ── RIGHT COLUMN: MOCKUP IMAGE WITH ZOOM-OUT ANIMATION ── */}
          <div className="lg:col-span-5 flex justify-center">
            <div className="relative w-full max-w-[320px] sm:max-w-[380px] lg:max-w-[420px]">
              
              {/* Ambient Glow behind phone */}
              <div className="absolute inset-0 bg-slate-950/15 rounded-[40px] blur-2xl transform scale-95 pointer-events-none" />

              {/* Viewport Frame */}
              <div className="relative h-[460px] sm:h-[560px] lg:h-[600px] rounded-[32px] overflow-hidden flex items-center justify-center p-2">

                {/* EXITING MOCKUP IMAGE */}
                {prevSlide && (
                  <div
                    key={`exit-img-${animatingKey}-${prevSlide.id}`}
                    className="absolute inset-0 hero-slide-exit flex items-center justify-center pointer-events-none"
                    aria-hidden="true"
                  >
                    <div className="relative w-full h-full drop-shadow-2xl">
                      <Image
                        src={prevSlide.imageUrl}
                        alt={prevSlide.screenTitle}
                        fill
                        sizes="(max-width: 1024px) 90vw, 420px"
                        className="object-contain"
                      />
                    </div>
                  </div>
                )}

                {/* ENTERING MOCKUP IMAGE (Slides in & zooms out) */}
                <div
                  key={`enter-img-${animatingKey}-${currentSlide.id}`}
                  className="absolute inset-0 hero-slide-enter flex items-center justify-center"
                >
                  <div className="relative w-full h-full drop-shadow-2xl">
                    <Image
                      src={currentSlide.imageUrl}
                      alt={currentSlide.screenTitle}
                      fill
                      sizes="(max-width: 1024px) 90vw, 420px"
                      className="object-contain"
                      priority
                    />
                  </div>

                  {/* Top Floating Badge */}
                  <div className="absolute top-4 left-4 right-4 pointer-events-none z-30 flex items-center justify-between">
                    <div className="bg-slate-950/90 backdrop-blur-md px-3 py-1 rounded-full text-[10px] sm:text-xs font-extrabold text-lime-400 uppercase tracking-wider border border-white/10 shadow-lg">
                      {currentSlide.category}
                    </div>
                    <div className="bg-emerald-500 text-slate-950 px-2.5 py-0.5 rounded-full text-[9px] sm:text-[10px] font-black uppercase tracking-wider shadow-md">
                      {currentSlide.rewardTag}
                    </div>
                  </div>

                </div>

              </div>

            </div>
          </div>

        </div>

        {/* ── 2. STATS ROW ── */}
        <div className="pt-8 sm:pt-10 border-t border-slate-950/10 grid grid-cols-1 md:grid-cols-3 gap-6 sm:gap-8 text-center md:text-left">

          <div className="space-y-1">
            <h3 className="text-3xl sm:text-4xl lg:text-5xl font-black text-slate-950 tracking-tight">
              100K+
            </h3>
            <p className="text-xs sm:text-sm font-semibold text-slate-900/80">
              Verified active members forming permission-based connections daily.
            </p>
          </div>

          <div className="space-y-1">
            <h3 className="text-3xl sm:text-4xl lg:text-5xl font-black text-slate-950 tracking-tight">
              ₦50M+
            </h3>
            <p className="text-xs sm:text-sm font-semibold text-slate-900/80">
              Direct rewards earned from retained, verified relationships.
            </p>
          </div>

          <div className="space-y-1">
            <div className="flex items-center justify-center md:justify-start gap-2">
              <h3 className="text-3xl sm:text-4xl lg:text-5xl font-black text-slate-950 tracking-tight">
                4.9/5
              </h3>
              <div className="flex items-center text-amber-500">
                <Star className="w-4 h-4 sm:w-5 sm:h-5 fill-current" />
              </div>
            </div>
            <p className="text-xs sm:text-sm font-semibold text-slate-900/80">
              TrustScore verified on mobile phone security and OTP gateway.
            </p>
          </div>

        </div>

      </div>
    </section>
  );
}
