'use client';

import React, { useState, useEffect } from 'react';
import Image from 'next/image';
import { ArrowRight, ShieldCheck, Wallet, Sparkles, TrendingUp, CheckCircle2, Star, ChevronLeft, ChevronRight } from 'lucide-react';

interface HeroSectionProps {
  activeMode: 'customer' | 'business';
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
    imageUrl: 'https://images.unsplash.com/photo-1567532939604-b6b5b0db2604?auto=format&fit=crop&w=1200&q=80',
    merchantName: 'Kemi Market Enterprises',
    category: 'Market Trading & Retail',
    rewardTag: '+₦25 Rewards',
    userName: 'Kemi A. (African Female Market Trader)',
    avatarText: 'KM',
    badgeBg: 'bg-emerald-600',
  },
  {
    id: 2,
    imageUrl: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=1200&q=80',
    merchantName: 'Amina Fashion Boutique',
    category: 'Apparel & Fashion Trade',
    rewardTag: '+₦25 Rewards',
    userName: 'Amina K. (Verified Boutique Owner)',
    avatarText: 'FK',
    badgeBg: 'bg-amber-600',
  },
  {
    id: 3,
    imageUrl: 'https://images.unsplash.com/photo-1589156280159-27698a70f29e?auto=format&fit=crop&w=1200&q=80',
    merchantName: 'Grace Food & Produce Trade',
    category: 'Agricultural & Food Marketing',
    rewardTag: '+₦25 Rewards',
    userName: 'Grace N. (Trade & Supply Merchant)',
    avatarText: 'GP',
    badgeBg: 'bg-emerald-700',
  },
  {
    id: 4,
    imageUrl: 'https://images.unsplash.com/photo-1531384441138-2736e62e0919?auto=format&fit=crop&w=1200&q=80',
    merchantName: 'TechBite Electronics',
    category: 'Gadgets & Mobility',
    rewardTag: '+₦25 Rewards',
    userName: 'Chidi O. (Tech Retailer)',
    avatarText: 'TB',
    badgeBg: 'bg-slate-900',
  },
];

/**
 * HeroSection Component.
 * Features responsive typography, permission-based copy, and an interactive image slider showcase featuring Black African entrepreneurs.
 */
export default function HeroSection({ activeMode, onOpenDownloadModal }: HeroSectionProps): React.JSX.Element {
  const [currentSlideIndex, setCurrentSlideIndex] = useState<number>(0);

  // Auto-play slide carousel every 5 seconds
  useEffect(() => {
    const timer = setInterval(() => {
      setCurrentSlideIndex((prev) => (prev + 1) % HERO_SLIDES.length);
    }, 5000);
    return () => clearInterval(timer);
  }, []);

  const handlePrevSlide = (): void => {
    setCurrentSlideIndex((prev) => (prev - 1 + HERO_SLIDES.length) % HERO_SLIDES.length);
  };

  const handleNextSlide = (): void => {
    setCurrentSlideIndex((prev) => (prev + 1) % HERO_SLIDES.length);
  };

  const activeSlide = HERO_SLIDES[currentSlideIndex];

  return (
    <section className="lime-hero-bg pt-32 pb-20 md:pt-40 md:pb-28 overflow-hidden">
      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12 relative z-10">
        
        {/* Main Grid: Headline & Interactive Slider */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-8 items-center">
          
          {/* Left Hero Column */}
          <div className="lg:col-span-7 space-y-6">
            
            {/* Pill Tagline Badge */}
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-slate-950/10 border border-slate-950/15 backdrop-blur-sm">
              <Sparkles className="w-4 h-4 text-slate-950" />
              <span className="text-xs sm:text-sm font-bold text-slate-950 tracking-wide uppercase">
                {activeMode === 'customer' 
                  ? 'Earn ₦25 Rewards For Retained Connections' 
                  : 'Permission-Based Customer Growth'}
              </span>
            </div>

            {/* Main Headline */}
            <h1 className="text-2xl sm:text-5xl lg:text-6xl font-black text-slate-950 tracking-tight leading-[1.15] sm:leading-[1.08]">
              {activeMode === 'customer' ? (
                <>
                  Build permission-based{' '}
                  <span className="relative inline-block text-slate-950">
                    customer connections.
                    <span className="absolute bottom-2 left-0 right-0 h-3 bg-slate-950/10 -z-10 rounded-full"></span>
                  </span>
                </>
              ) : (
                <>
                  Build your verified{' '}
                  <span className="underline decoration-slate-950/20 underline-offset-8">
                    customer relationships
                  </span>{' '}
                  effortlessly.
                </>
              )}
            </h1>

            {/* Description */}
            <p className="text-xs sm:text-base lg:text-lg text-slate-900/80 max-w-2xl font-medium leading-relaxed">
              {activeMode === 'customer' 
                ? "With NELO, earn ₦25 when you connect with verified local businesses you choose. Build genuine, lasting relationships with full consent and instant rewards."
                : "Connect with engaged, high-intent customers for ₦36 per connection. Run 24-hour status video ads, showcase verification badges, and scale your business."
              }
            </p>

            {/* Action Buttons & Features */}
            <div className="pt-2 flex flex-wrap items-center gap-3 sm:gap-4">
              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark"
              >
                <span>{activeMode === 'customer' ? 'Calculate & Earn Rewards' : 'Start Growth Campaign'}</span>
                <ArrowRight className="w-4 h-4 sm:w-5 sm:h-5 text-lime-400" />
              </button>

              <a
                href="#how-it-works"
                className="pill-btn-outline"
              >
                <span>How Connecting Works</span>
              </a>
            </div>

            {/* Micro Trust Checklist */}
            <div className="pt-4 flex flex-wrap items-center gap-3 sm:gap-6 text-[11px] sm:text-sm font-semibold text-slate-900/80">
              <div className="flex items-center gap-2">
                <CheckCircle2 className="w-4 h-4 text-emerald-800" />
                <span>Instant Bank Payouts</span>
              </div>
              <div className="flex items-center gap-2">
                <CheckCircle2 className="w-4 h-4 text-emerald-800" />
                <span>Verified Phone Security</span>
              </div>
              <div className="flex items-center gap-2">
                <CheckCircle2 className="w-4 h-4 text-emerald-800" />
                <span>100% Consented Exchange</span>
              </div>
            </div>

          </div>

          {/* Right Hero Column: Interactive Image Carousel Slider Showcase */}
          <div className="lg:col-span-5 relative">
            <div className="relative mx-auto max-w-md lg:max-w-none">
              
              {/* Main Card Graphic Container */}
              <div className="relative rounded-[15px] overflow-hidden shadow-2xl bg-white border border-slate-900/10 p-5 sm:p-6 transition-all">
                
                {/* Floating Wallet Header */}
                <div className="flex items-center justify-between pb-4 border-b border-slate-100 mb-4">
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-[15px] bg-emerald-500/10 flex items-center justify-center text-emerald-700">
                      <Wallet className="w-5 h-5" />
                    </div>
                    <div>
                      <p className="text-[10px] font-bold text-slate-400 uppercase tracking-wider">
                        {activeMode === 'customer' ? 'Wallet Balance' : 'Campaign Budget'}
                      </p>
                      <p className="text-lg sm:text-xl font-extrabold text-slate-950">
                        {activeMode === 'customer' ? '₦ 24,750.00' : '₦ 50,000.00'}
                      </p>
                    </div>
                  </div>

                  <div className="flex items-center gap-1 bg-lime-400 text-slate-950 px-2 py-0.5 sm:px-3 sm:py-1 rounded-full text-[9px] sm:text-xs font-extrabold whitespace-nowrap">
                    <TrendingUp className="w-3 h-3 text-slate-950" />
                    <span>+₦25.00 / Connection</span>
                  </div>
                </div>

                {/* Real Photography Image Carousel Display */}
                <div className="relative h-56 sm:h-64 rounded-[15px] overflow-hidden group border border-slate-200">
                  <Image
                    src={activeSlide.imageUrl}
                    alt={activeSlide.merchantName}
                    fill
                    sizes="(max-width: 768px) 100vw, 500px"
                    className="object-cover transition-all duration-700 ease-out group-hover:scale-105"
                    priority
                  />
                  <div className="absolute inset-0 bg-gradient-to-t from-slate-950/80 via-slate-950/20 to-transparent" />

                  {/* Top Category Badge */}
                  <div className="absolute top-3 left-3 bg-slate-950/80 backdrop-blur-md px-3 py-1 rounded-full text-[10px] font-bold text-lime-400 uppercase tracking-wider border border-white/10">
                    {activeSlide.category}
                  </div>

                  {/* Navigation Arrows */}
                  <button
                    type="button"
                    onClick={handlePrevSlide}
                    aria-label="Previous slide"
                    className="absolute left-2 top-1/2 -translate-y-1/2 w-8 h-8 rounded-full bg-slate-950/60 backdrop-blur-md text-white flex items-center justify-center opacity-80 hover:opacity-100 transition"
                  >
                    <ChevronLeft className="w-4 h-4" />
                  </button>

                  <button
                    type="button"
                    onClick={handleNextSlide}
                    aria-label="Next slide"
                    className="absolute right-2 top-1/2 -translate-y-1/2 w-8 h-8 rounded-full bg-slate-950/60 backdrop-blur-md text-white flex items-center justify-center opacity-80 hover:opacity-100 transition"
                  >
                    <ChevronRight className="w-4 h-4" />
                  </button>

                  {/* Bottom Image Caption Overlay */}
                  <div className="absolute bottom-3 left-3 right-3 flex items-center justify-between text-white">
                    <div>
                      <p className="font-extrabold text-sm text-white drop-shadow">
                        {activeSlide.merchantName}
                      </p>
                      <p className="text-[11px] text-slate-300 font-medium">
                        {activeSlide.userName}
                      </p>
                    </div>

                    <span className="text-[10px] font-extrabold text-lime-400 bg-slate-950/90 px-2.5 py-1 rounded-full border border-lime-400/30">
                      {activeSlide.rewardTag}
                    </span>
                  </div>
                </div>

                {/* Slider Dots Indicator */}
                <div className="mt-4 flex items-center justify-center gap-1.5">
                  {HERO_SLIDES.map((slide, index) => (
                    <button
                      key={slide.id}
                      type="button"
                      onClick={() => setCurrentSlideIndex(index)}
                      aria-label={`Go to slide ${index + 1}`}
                      className={`h-1.5 rounded-full transition-all ${
                        currentSlideIndex === index
                          ? 'w-6 bg-slate-950'
                          : 'w-1.5 bg-slate-300 hover:bg-slate-500'
                      }`}
                    />
                  ))}
                </div>

                {/* Floating Member Tag Badge */}
                <div className="mt-4 pt-3 border-t border-slate-100 flex items-center justify-between">
                  <div className="flex items-center gap-2">
                    <div className="flex -space-x-2">
                      <div className="w-7 h-7 rounded-full bg-emerald-500 border-2 border-white text-[10px] font-bold text-white flex items-center justify-center">
                        A
                      </div>
                      <div className="w-7 h-7 rounded-full bg-slate-900 border-2 border-white text-[10px] font-bold text-lime-400 flex items-center justify-center">
                        B
                      </div>
                      <div className="w-7 h-7 rounded-full bg-lime-400 border-2 border-white text-[10px] font-bold text-slate-900 flex items-center justify-center">
                        C
                      </div>
                    </div>
                    <span className="text-xs font-semibold text-slate-700">
                      Emmanuel &amp; 100K+ members
                    </span>
                  </div>
                  <ShieldCheck className="w-5 h-5 text-emerald-600" />
                </div>

              </div>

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

      </div>
    </section>
  );
}
