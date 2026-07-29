'use client';

import React, { useState, useEffect } from 'react';
import Image from 'next/image';
import { ArrowRight, ShieldCheck, Wallet, Sparkles, TrendingUp, CheckCircle2, Star } from 'lucide-react';

interface HeroSectionProps {
  activeMode?: 'customer' | 'business';
  onOpenDownloadModal: () => void;
}

interface HeroSlide {
  id: number;
  imageUrl: string;
  merchantName: string;
  category: string;
  rewardTag: string;
  userName: string;
  avatarText: string;
  badgeBg: string;
}

const HERO_SLIDES: HeroSlide[] = [
  {
    id: 1,
    imageUrl: 'https://images.unsplash.com/photo-1567532939604-b6b5b0db2604?auto=format&fit=crop&w=1400&q=80',
    merchantName: 'Kemi Market Digital Hub',
    category: 'Mobile Trading & Commerce',
    rewardTag: '+₦25 Rewards / Connection',
    userName: 'Kemi A. (Black Woman Pressing Phone)',
    avatarText: 'KM',
    badgeBg: 'bg-emerald-600',
  },
  {
    id: 2,
    imageUrl: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=1400&q=80',
    merchantName: 'Amina Fashion Studio',
    category: 'Apparel & Lifestyle',
    rewardTag: '+₦25 Rewards / Connection',
    userName: 'Amina K. (Boutique Owner Pressing Phone)',
    avatarText: 'FK',
    badgeBg: 'bg-amber-600',
  },
  {
    id: 3,
    imageUrl: 'https://images.unsplash.com/photo-1531384441138-2736e62e0919?auto=format&fit=crop&w=1400&q=80',
    merchantName: 'Chidi Tech Mobility',
    category: 'Smartphones & Electronics',
    rewardTag: '+₦25 Rewards / Connection',
    userName: 'Chidi O. (Black Man Pressing Smartphone)',
    avatarText: 'CT',
    badgeBg: 'bg-slate-900',
  },
  {
    id: 4,
    imageUrl: 'https://images.unsplash.com/photo-1589156280159-27698a70f29e?auto=format&fit=crop&w=1400&q=80',
    merchantName: 'Grace Produce & Food Supply',
    category: 'Agricultural & Supply',
    rewardTag: '+₦25 Rewards / Connection',
    userName: 'Grace N. (Food Merchant Pressing Phone)',
    avatarText: 'GP',
    badgeBg: 'bg-emerald-700',
  },
  {
    id: 5,
    imageUrl: 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=1400&q=80',
    merchantName: 'Nneka & Emeka Digital Studio',
    category: 'Collaborative Mobile Trade',
    rewardTag: '+₦25 Rewards / Connection',
    userName: 'Nneka & Emeka (Black Couple Pressing Phone)',
    avatarText: 'NE',
    badgeBg: 'bg-indigo-600',
  },
  {
    id: 6,
    imageUrl: 'https://images.unsplash.com/photo-1556157382-97eda2d62296?auto=format&fit=crop&w=1400&q=80',
    merchantName: 'David Commerce & Logistics',
    category: 'Logistics & Growth',
    rewardTag: '+₦25 Rewards / Connection',
    userName: 'David A. (Black Entrepreneur Pressing Phone)',
    avatarText: 'DC',
    badgeBg: 'bg-lime-600',
  },
];

/**
 * HeroSection Component.
 * Features 6 distinct slides with Black women & men pressing smartphones & conducting business,
 * positioned with 15px Rounded Hero Slider Container ABOVE and Main Headline Text & CTAs UNDER IT.
 */
export default function HeroSection({ activeMode = 'customer', onOpenDownloadModal }: HeroSectionProps): React.JSX.Element {
  const [currentSlideIndex, setCurrentSlideIndex] = useState<number>(0);

  // Auto-play slide carousel every 5 seconds
  useEffect(() => {
    const timer = setInterval(() => {
      setCurrentSlideIndex((prev) => (prev + 1) % HERO_SLIDES.length);
    }, 5000);
    return () => clearInterval(timer);
  }, []);

  const activeSlide = HERO_SLIDES[currentSlideIndex];

  return (
    <section className="lime-hero-bg pt-[74px] sm:pt-36 pb-16 sm:pb-24 overflow-hidden">
      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12 relative z-10">
        
        {/* 1. HERO IMAGE CARD SLIDER CONTAINER (POSITIONED FIRST / ABOVE) */}
        <div className="rounded-[15px] border border-slate-900/15 shadow-sm bg-white p-3 sm:p-5 md:p-6 relative overflow-hidden backdrop-blur-md mb-12 sm:mb-16">
          
          {/* Main Hero Photography Image Slider */}
          <div className="relative h-[300px] sm:h-[480px] md:h-[580px] lg:h-[720px] xl:h-[760px] rounded-[15px] overflow-hidden group border border-slate-200">
            <Image
              src={activeSlide.imageUrl}
              alt={activeSlide.merchantName}
              fill
              sizes="(max-width: 1480px) 100vw, 1480px"
              className="object-cover transition-all duration-700 ease-in-out group-hover:scale-105"
              priority
            />
            <div className="absolute inset-0 bg-gradient-to-t from-slate-950/90 via-slate-950/25 to-transparent" />

            {/* Top Category Badge & Floating Wallet Preview */}
            <div className="absolute top-3 sm:top-4 left-3 sm:left-4 right-3 sm:right-4 flex items-center justify-between pointer-events-none">
              <div className="bg-slate-950/85 backdrop-blur-md px-2.5 sm:px-4 py-1 sm:py-1.5 rounded-full text-[10px] sm:text-xs font-bold text-lime-400 uppercase tracking-wider border border-white/10 shadow-sm">
                {activeSlide.category}
              </div>

              {/* Floating Wallet Preview Card */}
              <div className="hidden sm:flex items-center gap-3 bg-white/95 backdrop-blur-xl px-4 py-2 rounded-[15px] shadow-sm border border-slate-200">
                <div className="w-8 h-8 rounded-[10px] bg-emerald-500/10 flex items-center justify-center text-emerald-700">
                  <Wallet className="w-4 h-4" />
                </div>
                <div>
                  <p className="text-[9px] font-bold text-slate-400 uppercase">Wallet Balance</p>
                  <p className="text-xs font-black text-slate-950">₦ 24,750.00</p>
                </div>
                <div className="flex items-center gap-1 bg-lime-400 text-slate-950 px-2 py-0.5 rounded-full text-[9px] font-extrabold ml-1">
                  <TrendingUp className="w-3 h-3 text-slate-950" />
                  <span>+₦25 Rewards</span>
                </div>
              </div>
            </div>

            {/* Bottom Caption Info Overlay */}
            <div className="absolute bottom-3 sm:bottom-4 left-3 sm:left-4 right-3 sm:right-4 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 sm:gap-3 text-white">
              <div>
                <h3 className="font-black text-sm sm:text-2xl lg:text-3xl text-white drop-shadow-sm">
                  {activeSlide.merchantName}
                </h3>
                <p className="text-[10px] sm:text-xs lg:text-sm text-slate-200 font-medium">
                  {activeSlide.userName}
                </p>
              </div>

              <div className="flex items-center gap-1.5 sm:gap-3 max-w-full overflow-hidden">
                <span className="text-[9px] sm:text-xs font-extrabold text-lime-400 bg-slate-950/90 px-2 sm:px-3.5 py-0.5 sm:py-1.5 rounded-full border border-lime-400/40 shadow-sm truncate max-w-[150px] sm:max-w-none">
                  {activeSlide.rewardTag}
                </span>

                <div className="flex items-center gap-1 sm:gap-2 bg-slate-950/80 backdrop-blur-md px-2 sm:px-3.5 py-0.5 sm:py-1.5 rounded-full text-[9px] sm:text-xs text-white truncate max-w-[130px] sm:max-w-none">
                  <ShieldCheck className="w-3 h-3 sm:w-4 sm:h-4 text-emerald-400 shrink-0" />
                  <span className="truncate">Verified 2-Way Sync</span>
                </div>
              </div>
            </div>

          </div>

          {/* 6-Item Thumbnail Selector Strip (15px Border Radius styling) */}
          <div className="mt-4 grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-2.5">
            {HERO_SLIDES.map((slide, index) => (
              <button
                key={slide.id}
                type="button"
                onClick={() => setCurrentSlideIndex(index)}
                className={`p-2 sm:p-2.5 rounded-[15px] border text-left transition-all flex items-center gap-2 sm:gap-2.5 overflow-hidden min-w-0 ${
                  currentSlideIndex === index
                    ? 'bg-slate-950 text-white border-slate-950 shadow-sm scale-[1.02]'
                    : 'bg-slate-50 text-slate-700 border-slate-200 hover:bg-slate-100'
                }`}
              >
                <div className="relative w-7 h-7 sm:w-8 sm:h-8 rounded-[8px] overflow-hidden shrink-0">
                  <Image
                    src={slide.imageUrl}
                    alt={slide.merchantName}
                    fill
                    className="object-cover"
                  />
                </div>
                <div className="min-w-0 flex-1 overflow-hidden">
                  <p className="text-[9px] sm:text-[10px] font-extrabold truncate leading-tight">
                    {slide.merchantName}
                  </p>
                  <p className={`text-[8px] sm:text-[9px] font-medium truncate mt-0.5 ${currentSlideIndex === index ? 'text-lime-400' : 'text-slate-500'}`}>
                    {slide.category}
                  </p>
                </div>
              </button>
            ))}
          </div>

        </div>

        {/* 2. MAIN HEADLINE BANNER & DESCRIPTION TEXT (POSITIONED SECOND / UNDER IT) */}
        <div className="max-w-4xl mx-auto text-center space-y-6">
          
          {/* Pill Tagline Badge */}
          <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-slate-950/10 border border-slate-950/15 backdrop-blur-sm">
            <Sparkles className="w-4 h-4 text-slate-950" />
            <span className="text-xs sm:text-sm font-bold text-slate-950 tracking-wide uppercase">
              {activeMode === 'customer' 
                ? 'Permission-Based Customer Relationship Platform' 
                : 'Verified Customer Acquisition Gateway'}
            </span>
          </div>

          {/* Main Headline */}
          <h1 className="text-3xl sm:text-5xl lg:text-6xl font-black text-slate-950 tracking-tight leading-[1.12]">
            Build permission-based{' '}
            <span className="relative inline-block text-slate-950">
              customer connections
              <span className="absolute bottom-2 left-0 right-0 h-3 bg-slate-950/10 -z-10 rounded-full"></span>
            </span>{' '}
            &amp; earn ₦25 rewards.
          </h1>

          {/* Subtitle Description */}
          <p className="text-sm sm:text-base lg:text-lg text-slate-900/80 max-w-2xl mx-auto font-medium leading-relaxed">
            With NELO Marketplace, connect with verified African local businesses you choose. Build genuine, lasting relationships with full consent, instant bank payouts, and 24-hour status video ads.
          </p>

          {/* Action Buttons */}
          <div className="pt-2 flex flex-wrap items-center justify-center gap-3 sm:gap-4">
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
          <div className="pt-4 flex flex-wrap items-center justify-center gap-4 sm:gap-8 text-xs font-semibold text-slate-900/80">
            <div className="flex items-center gap-2">
              <CheckCircle2 className="w-4 h-4 text-emerald-800" />
              <span>Instant Bank Payouts</span>
            </div>
            <div className="flex items-center gap-2">
              <CheckCircle2 className="w-4 h-4 text-emerald-800" />
              <span>Verified Mobile Security</span>
            </div>
            <div className="flex items-center gap-2">
              <CheckCircle2 className="w-4 h-4 text-emerald-800" />
              <span>100% Consented Exchange</span>
            </div>
          </div>

        </div>

        {/* Stats Row */}
        <div className="mt-14 sm:mt-20 pt-8 sm:pt-10 border-t border-slate-950/10 grid grid-cols-1 md:grid-cols-3 gap-6 sm:gap-8 text-center md:text-left">
          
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

        {/* ── Real App Screen Showcase ── */}
        <div className="mt-16 sm:mt-20">
          {/* Label */}
          <div className="text-center mb-8">
            <span className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-slate-950/8 border border-slate-950/12 text-slate-950 text-xs font-bold uppercase tracking-wider">
              <span className="w-1.5 h-1.5 rounded-full bg-emerald-600 inline-block" />
              Live App Screenshots
            </span>
          </div>

          {/* 3 phones in a row */}
          <div className="flex items-end justify-center gap-4 sm:gap-6 lg:gap-10">

            {/* Left phone — Discover (slightly lower) */}
            <div className="relative w-[130px] sm:w-[180px] lg:w-[220px] mb-4 drop-shadow-xl transition-transform duration-300 hover:-translate-y-2">
              <Image
                src="/nelo_mockup_discover.png"
                alt="NELO Discover Screen — find local businesses"
                width={680}
                height={940}
                className="w-full h-auto object-contain"
              />
              <div className="absolute -bottom-6 left-1/2 -translate-x-1/2 text-center whitespace-nowrap">
                <span className="text-[9px] sm:text-[10px] font-extrabold text-slate-500 uppercase tracking-wider">Discover</span>
              </div>
            </div>

            {/* Center phone — Wallet (raised / hero position) */}
            <div className="relative w-[150px] sm:w-[210px] lg:w-[260px] drop-shadow-2xl transition-transform duration-300 hover:-translate-y-2 z-10">
              <Image
                src="/nelo_mockup_wallet.png"
                alt="NELO Wallet Screen — ₦18,450 earned balance"
                width={760}
                height={1040}
                className="w-full h-auto object-contain"
                priority
              />
              <div className="absolute -bottom-6 left-1/2 -translate-x-1/2 text-center whitespace-nowrap">
                <span className="text-[9px] sm:text-[10px] font-extrabold text-slate-500 uppercase tracking-wider">Wallet</span>
              </div>
            </div>

            {/* Right phone — Profile (slightly lower) */}
            <div className="relative w-[130px] sm:w-[180px] lg:w-[220px] mb-4 drop-shadow-xl transition-transform duration-300 hover:-translate-y-2">
              <Image
                src="/nelo_mockup_profile.png"
                alt="NELO Profile Screen — your syncs and earnings"
                width={680}
                height={940}
                className="w-full h-auto object-contain"
              />
              <div className="absolute -bottom-6 left-1/2 -translate-x-1/2 text-center whitespace-nowrap">
                <span className="text-[9px] sm:text-[10px] font-extrabold text-slate-500 uppercase tracking-wider">Profile</span>
              </div>
            </div>

          </div>
        </div>

      </div>
    </section>
  );
}
