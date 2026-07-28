'use client';

import React from 'react';
import { ArrowRight, ShieldCheck, Wallet, Sparkles, TrendingUp, CheckCircle2, Star } from 'lucide-react';

interface HeroSectionProps {
  activeMode: 'customer' | 'business';
  onOpenDownloadModal: () => void;
}

/**
 * HeroSection Component.
 * Framed strictly around permission-based relationships and retained connection rewards according to relationship_rules.md.
 */
export default function HeroSection({ activeMode, onOpenDownloadModal }: HeroSectionProps): React.JSX.Element {
  return (
    <section className="lime-hero-bg pt-32 pb-20 md:pt-40 md:pb-28 overflow-hidden">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 relative z-10">
        
        {/* Main Grid: Headline & Interactive Floating Preview */}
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

          {/* Right Hero Column: Floating Cards (Matching image mockup style) */}
          <div className="lg:col-span-5 relative">
            <div className="relative mx-auto max-w-md lg:max-w-none">
              
              {/* Main Card Graphic Container */}
              <div className="relative rounded-[15px] overflow-hidden shadow-2xl bg-white border border-slate-900/10 p-6 sm:p-8 animate-float">
                
                {/* Floating Wallet Header */}
                <div className="flex items-center justify-between pb-6 border-b border-slate-100">
                  <div className="flex items-center gap-3">
                    <div className="w-12 h-12 rounded-[15px] bg-emerald-500/10 flex items-center justify-center text-emerald-700">
                      <Wallet className="w-6 h-6" />
                    </div>
                    <div>
                      <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">
                        {activeMode === 'customer' ? 'Wallet Balance' : 'Campaign Budget'}
                      </p>
                      <p className="text-xl sm:text-2xl font-extrabold text-slate-950">
                        {activeMode === 'customer' ? '₦ 24,750.00' : '₦ 50,000.00'}
                      </p>
                    </div>
                  </div>

                  <div className="flex items-center gap-1 bg-lime-400 text-slate-950 px-2 py-0.5 sm:px-3 sm:py-1.5 rounded-full text-[9px] sm:text-xs font-extrabold whitespace-nowrap">
                    <TrendingUp className="w-3 h-3 sm:w-3.5 sm:h-3.5" />
                    <span>+₦25.00 / Connection</span>
                  </div>
                </div>

                {/* Simulated Connection Item */}
                <div className="mt-6 space-y-4">
                  <div className="p-4 rounded-[15px] bg-slate-50 border border-slate-100 flex items-center justify-between">
                    <div className="flex items-center gap-3">
                      <div className="w-10 h-10 rounded-full bg-emerald-600 text-white flex items-center justify-center font-bold text-sm">
                        FK
                      </div>
                      <div>
                        <p className="font-bold text-slate-900 text-sm">Fashion Hub Lagos</p>
                        <p className="text-xs text-slate-500">Connected via Fashion Category</p>
                      </div>
                    </div>
                    <span className="text-[10px] sm:text-xs font-extrabold text-emerald-600 bg-emerald-50 px-2 sm:px-2.5 py-1 rounded-full border border-emerald-200">
                      +₦25 Rewards
                    </span>
                  </div>

                  <div className="p-4 rounded-[15px] bg-slate-50 border border-slate-100 flex items-center justify-between">
                    <div className="flex items-center gap-3">
                      <div className="w-10 h-10 rounded-full bg-slate-900 text-lime-400 flex items-center justify-center font-bold text-sm">
                        TB
                      </div>
                      <div>
                        <p className="font-bold text-slate-900 text-sm">TechBite Electronics</p>
                        <p className="text-xs text-slate-500">Connected via Gadgets Category</p>
                      </div>
                    </div>
                    <span className="text-[10px] sm:text-xs font-extrabold text-emerald-600 bg-emerald-50 px-2 sm:px-2.5 py-1 rounded-full border border-emerald-200">
                      +₦25 Rewards
                    </span>
                  </div>
                </div>

                {/* Floating Member Tag Badge */}
                <div className="mt-6 pt-4 border-t border-slate-100 flex items-center justify-between">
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
