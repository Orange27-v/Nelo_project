'use client';

import React, { useState } from 'react';
import Image from 'next/image';
import Link from 'next/link';
import {
  ShieldCheck,
  Star,
  Zap,
  Award,
  CheckCircle2,
  Users,
  ArrowRight,
  Smartphone,
  Bell,
  TrendingUp,
  Lock,
} from 'lucide-react';
import Navbar from '@/components/Navbar';
import Footer from '@/components/Footer';

type Platform = 'android' | 'ios';

const FEATURES = [
  {
    icon: Award,
    title: '₦25 Per Connection',
    description: 'Earn real cash rewards for every verified customer you retain — paid instantly to your bank.',
  },
  {
    icon: ShieldCheck,
    title: 'OTP Verified Sync',
    description: 'Every connection is secured with phone-number OTP verification. No spam, no fake contacts.',
  },
  {
    icon: Zap,
    title: 'Instant Bank Payouts',
    description: 'Withdraw earnings directly to any Nigerian bank account in seconds with zero fees.',
  },
  {
    icon: Bell,
    title: '24-Hour Status Ads',
    description: 'Businesses push updates through story-style status videos you actually want to see.',
  },
  {
    icon: TrendingUp,
    title: 'Audience Growth Tools',
    description: 'Merchants access real analytics dashboards to track verified audience reach and retention.',
  },
  {
    icon: Lock,
    title: 'Permission-First Design',
    description: 'You always stay in control. Accept or disconnect from any merchant at any time.',
  },
];

const TESTIMONIALS = [
  {
    name: 'Adaeze O.',
    role: 'Customer · Lagos',
    quote: 'I earned ₦4,500 in my first week just connecting with shops near me. This app is a game changer.',
    rating: 5,
  },
  {
    name: 'Emeka B.',
    role: 'Merchant · Abuja',
    quote: 'Our repeat customer rate jumped by 40% in one month. NELO gives us real, consented reach.',
    rating: 5,
  },
  {
    name: 'Fatimah S.',
    role: 'Customer · Kano',
    quote: 'Finally a reward app that actually pays out. My family uses it at every market visit.',
    rating: 5,
  },
];

const STATS = [
  { value: '100K+', label: 'Downloads' },
  { value: '4.9★', label: 'App Rating' },
  { value: '₦25', label: 'Per Connection' },
  { value: '0', label: 'Withdrawal Fees' },
];

/** Google Play SVG icon */
function PlayStoreIcon({ className }: { className?: string }) {
  return (
    <svg className={className} viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M3.609 1.814L13.792 12 3.61 22.186a1.44 1.44 0 01-.61-.986V2.8a1.44 1.44 0 01.609-.986z" fill="#00D2FF" />
      <path d="M17.156 8.636l-3.364 3.364 3.364 3.364 3.82-2.17a1.42 1.42 0 000-2.388l-3.82-2.17z" fill="#FFD000" />
      <path d="M3.609 1.814L13.792 12l3.364-3.364L5.344.409a1.42 1.42 0 00-1.735 1.405z" fill="#00F076" />
      <path d="M13.792 12L3.609 22.186A1.42 1.42 0 005.344 23.591l11.812-6.591-3.364-3.364z" fill="#FF3A44" />
    </svg>
  );
}

/** Apple App Store SVG icon */
function AppStoreIcon({ className }: { className?: string }) {
  return (
    <svg className={className} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
      <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 4.02c.64-.78 1.08-1.85.96-2.92-.93.04-2.06.62-2.73 1.4-.6.69-1.12 1.79-.98 2.85 1.04.08 2.11-.55 2.75-1.33z" />
    </svg>
  );
}

/**
 * DownloadPage — Full standalone page for the NELO app download hub.
 * Showcases platform selection (Android / iOS), features, testimonials, and CTAs.
 */
export default function DownloadPage(): React.JSX.Element {
  const [platform, setPlatform] = useState<Platform>('android');
  const [downloading, setDownloading] = useState<boolean>(false);
  const [downloadSuccess, setDownloadSuccess] = useState<boolean>(false);

  const handleDownload = (): void => {
    setDownloading(true);
    setTimeout(() => {
      setDownloading(false);
      setDownloadSuccess(true);
    }, 2000);
  };

  const handleReset = (): void => {
    setDownloadSuccess(false);
    setDownloading(false);
  };

  const isAndroid = platform === 'android';

  return (
    <div className="min-h-screen bg-white font-sans">

      {/* ─── Real Navbar ─────────────────────────────────────────── */}
      <Navbar
        activeMode="customer"
        setActiveMode={() => {}}
        onOpenDownloadModal={() => window.scrollTo({ top: 0, behavior: 'smooth' })}
      />

      {/* ─── Hero / Download CTA ─────────────────────────────────── */}
      <section className="relative overflow-hidden bg-slate-950 text-white">
        {/* Background radial glow */}
        <div
          className="absolute inset-0 pointer-events-none"
          style={{
            background:
              'radial-gradient(ellipse 80% 60% at 50% -10%, rgba(134,245,84,0.18) 0%, transparent 70%)',
          }}
        />

        <div className="max-w-6xl mx-auto px-4 sm:px-8 py-16 sm:py-24 lg:py-32 relative z-10">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 lg:gap-16 items-center">

            {/* Left: Copy + CTA */}
            <div className="space-y-8">
              {/* Badge */}
              <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-white/10 border border-white/20 text-lime-400 text-xs font-bold uppercase tracking-wider">
                <Smartphone className="w-3.5 h-3.5" />
                <span>Available Now on Mobile</span>
              </div>

              <div className="space-y-4">
                <h1 className="text-4xl sm:text-5xl lg:text-6xl font-black tracking-tight leading-[1.1]">
                  The app that{' '}
                  <span
                    className="text-transparent bg-clip-text"
                    style={{ backgroundImage: 'linear-gradient(135deg, #86F554, #5CB770)' }}
                  >
                    pays you
                  </span>{' '}
                  to connect.
                </h1>

                <p className="text-slate-300 text-base sm:text-lg leading-relaxed max-w-md">
                  Download NELO and earn <span className="text-lime-400 font-bold">₦25 per verified connection</span> with
                  local businesses — paid instantly to your bank account.
                </p>
              </div>

              {/* Stats row */}
              <div className="grid grid-cols-4 gap-3">
                {STATS.map((stat) => (
                  <div
                    key={stat.label}
                    className="text-center p-3 rounded-[12px] bg-white/5 border border-white/10"
                  >
                    <p className="text-lg sm:text-xl font-black text-white">{stat.value}</p>
                    <p className="text-[10px] text-slate-400 font-semibold mt-0.5">{stat.label}</p>
                  </div>
                ))}
              </div>

              {/* Platform Switcher */}
              <div className="flex bg-white/10 border border-white/15 p-1.5 rounded-[15px] max-w-sm">
                <button
                  type="button"
                  id="platform-android"
                  onClick={() => { setPlatform('android'); handleReset(); }}
                  className={`flex-1 flex items-center justify-center gap-2 py-3 px-4 rounded-[12px] text-xs font-extrabold transition-all ${
                    isAndroid
                      ? 'bg-white text-slate-950 shadow-lg'
                      : 'text-slate-300 hover:text-white'
                  }`}
                >
                  <PlayStoreIcon className="w-4 h-4" />
                  <span>Android</span>
                </button>

                <button
                  type="button"
                  id="platform-ios"
                  onClick={() => { setPlatform('ios'); handleReset(); }}
                  className={`flex-1 flex items-center justify-center gap-2 py-3 px-4 rounded-[12px] text-xs font-extrabold transition-all ${
                    !isAndroid
                      ? 'bg-white text-slate-950 shadow-lg'
                      : 'text-slate-300 hover:text-white'
                  }`}
                >
                  <AppStoreIcon className="w-4 h-4" />
                  <span>iPhone</span>
                </button>
              </div>

              {/* Download CTA */}
              {downloadSuccess ? (
                <div
                  id="download-success-banner"
                  className="flex items-center gap-3 p-4 rounded-[15px] bg-emerald-500/20 border border-emerald-400/40 text-emerald-300 animate-fadeIn"
                >
                  <CheckCircle2 className="w-6 h-6 shrink-0 text-emerald-400" />
                  <div>
                    <p className="font-extrabold text-sm text-emerald-300">
                      {isAndroid ? 'Opening Google Play…' : 'Opening App Store…'}
                    </p>
                    <p className="text-xs text-emerald-400/80 mt-0.5">
                      {isAndroid
                        ? 'Redirecting to Google Play Store for NELO Marketplace'
                        : 'Redirecting to Apple App Store for NELO Marketplace'}
                    </p>
                  </div>
                </div>
              ) : (
                <div className="flex flex-col sm:flex-row gap-3">
                  <button
                    type="button"
                    id="download-cta-primary"
                    onClick={handleDownload}
                    disabled={downloading}
                    className="pill-btn-lime justify-center text-sm py-4 px-8 font-black"
                  >
                    {downloading ? (
                      <span className="flex items-center gap-2">
                        <span className="w-4 h-4 border-2 border-slate-950 border-t-transparent rounded-full animate-spin" />
                        <span>Connecting to {isAndroid ? 'Google Play' : 'App Store'}…</span>
                      </span>
                    ) : (
                      <span className="flex items-center gap-2">
                        {isAndroid ? (
                          <PlayStoreIcon className="w-5 h-5" />
                        ) : (
                          <AppStoreIcon className="w-5 h-5 text-slate-950" />
                        )}
                        <span>
                          {isAndroid ? 'Get it on Google Play' : 'Download on App Store'}
                        </span>
                        <ArrowRight className="w-4 h-4" />
                      </span>
                    )}
                  </button>

                  <Link
                    href="/"
                    id="download-learn-more"
                    className="pill-btn-outline justify-center text-sm py-4 px-8 font-bold text-slate-300 border-white/20"
                    style={{ backgroundColor: 'rgba(255,255,255,0.08)', color: '#e2e8f0' }}
                  >
                    Learn More
                  </Link>
                </div>
              )}

              {/* Micro-copy */}
              <p className="text-xs text-slate-500">
                {isAndroid
                  ? 'Android 8.0+ required · 100K+ downloads · v2.4.0'
                  : 'iOS 15.0+ required · iPhone & iPad · v2.4.0'}
              </p>
            </div>

            {/* Right: Real Phone Mockup — Wallet Screen */}
            <div className="flex justify-center lg:justify-end">
              <div className="relative">
                {/* Ambient glow behind the phone */}
                <div
                  className="absolute inset-0 blur-3xl opacity-25 pointer-events-none"
                  style={{ backgroundColor: '#86F554', transform: 'scale(0.7)' }}
                />

                {/* 3D iPhone mockup photo */}
                <div className="relative w-[280px] sm:w-[340px] lg:w-[380px] drop-shadow-2xl">
                  <Image
                    src="/nelo_mockup_wallet.png"
                    alt="NELO Wallet Screen — ₦18,450 available to withdraw with recent sync earnings"
                    width={760}
                    height={1040}
                    className="w-full h-auto object-contain"
                    priority
                  />
                </div>

                {/* Floating badge — top left */}
                <div className="absolute -left-4 top-12 bg-white rounded-[12px] px-3 py-2 shadow-xl border border-slate-100 animate-float">
                  <div className="flex items-center gap-2">
                    <div className="w-6 h-6 rounded-full bg-emerald-100 flex items-center justify-center">
                      <Award className="w-3.5 h-3.5 text-emerald-700" />
                    </div>
                    <div>
                      <p className="text-[10px] font-black text-slate-950">+₦25 Earned</p>
                      <p className="text-[9px] text-slate-500">New connection</p>
                    </div>
                  </div>
                </div>

                {/* Floating badge — bottom right */}
                <div
                  className="absolute -right-4 bottom-20 bg-white rounded-[12px] px-3 py-2 shadow-xl border border-slate-100"
                >
                  <div className="flex items-center gap-2">
                    <ShieldCheck className="w-4 h-4 text-emerald-600 shrink-0" />
                    <div>
                      <p className="text-[10px] font-black text-slate-950">OTP Verified</p>
                      <p className="text-[9px] text-slate-500">Secure sync</p>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* ─── Platform Store Cards ─────────────────────────────────── */}
      <section className="py-16 sm:py-24 bg-slate-50">
        <div className="max-w-6xl mx-auto px-4 sm:px-8">
          <div className="text-center mb-12 space-y-3">
            <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-slate-900 text-lime-400 text-xs font-bold uppercase tracking-wider">
              <Smartphone className="w-3.5 h-3.5" />
              <span>Available on Both Platforms</span>
            </div>
            <h2 className="text-3xl sm:text-4xl font-extrabold text-slate-950">
              Choose your platform
            </h2>
            <p className="text-slate-500 text-sm sm:text-base max-w-lg mx-auto">
              NELO is fully available on both Android and iPhone with identical features, performance, and experience.
            </p>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-6 max-w-3xl mx-auto">

            {/* Android card */}
            <div
              id="store-card-android"
              className="card-white-floating p-6 sm:p-8 space-y-5 cursor-pointer group"
              onClick={() => { setPlatform('android'); document.getElementById('download-cta-primary')?.scrollIntoView({ behavior: 'smooth', block: 'center' }); }}
            >
              <div className="flex items-center gap-3">
                <div className="w-12 h-12 rounded-[14px] bg-slate-950 flex items-center justify-center shadow-md">
                  <PlayStoreIcon className="w-6 h-6" />
                </div>
                <div>
                  <p className="font-black text-slate-950 text-lg">Google Play</p>
                  <p className="text-xs text-slate-500 font-semibold">Android 8.0+</p>
                </div>
              </div>

              <div className="space-y-2">
                <div className="flex items-center gap-1 text-amber-500">
                  {Array.from({ length: 5 }).map((_, i) => (
                    <Star key={i} className="w-4 h-4 fill-current" />
                  ))}
                  <span className="ml-1 text-xs font-extrabold text-slate-950">4.9</span>
                  <span className="text-xs text-slate-400">(8.2K reviews)</span>
                </div>
                <p className="text-xs text-slate-600">100,000+ downloads · Free · Business category</p>
              </div>

              <div className="flex flex-wrap gap-2">
                <span className="px-2.5 py-1 rounded-full bg-emerald-50 text-emerald-800 font-bold text-[10px] border border-emerald-200">
                  ✓ Instant Payouts
                </span>
                <span className="px-2.5 py-1 rounded-full bg-blue-50 text-blue-800 font-bold text-[10px] border border-blue-200">
                  ✓ Offline Support
                </span>
              </div>

              <button
                type="button"
                className="w-full pill-btn-dark justify-center text-sm py-3 group-hover:scale-[1.01] transition-transform"
              >
                <PlayStoreIcon className="w-4 h-4" />
                <span>Get on Google Play</span>
                <ArrowRight className="w-4 h-4" />
              </button>
            </div>

            {/* iOS card */}
            <div
              id="store-card-ios"
              className="card-white-floating p-6 sm:p-8 space-y-5 cursor-pointer group"
              onClick={() => { setPlatform('ios'); document.getElementById('download-cta-primary')?.scrollIntoView({ behavior: 'smooth', block: 'center' }); }}
            >
              <div className="flex items-center gap-3">
                <div className="w-12 h-12 rounded-[14px] bg-slate-950 flex items-center justify-center shadow-md">
                  <AppStoreIcon className="w-6 h-6 text-white" />
                </div>
                <div>
                  <p className="font-black text-slate-950 text-lg">App Store</p>
                  <p className="text-xs text-slate-500 font-semibold">iOS 15.0+ · iPhone & iPad</p>
                </div>
              </div>

              <div className="space-y-2">
                <div className="flex items-center gap-1 text-amber-500">
                  {Array.from({ length: 5 }).map((_, i) => (
                    <Star key={i} className="w-4 h-4 fill-current" />
                  ))}
                  <span className="ml-1 text-xs font-extrabold text-slate-950">4.9</span>
                  <span className="text-xs text-slate-400">(4.6K reviews)</span>
                </div>
                <p className="text-xs text-slate-600">Rated 4+ · Free · #1 in Business</p>
              </div>

              <div className="flex flex-wrap gap-2">
                <span className="px-2.5 py-1 rounded-full bg-emerald-50 text-emerald-800 font-bold text-[10px] border border-emerald-200">
                  ✓ Face ID Secure
                </span>
                <span className="px-2.5 py-1 rounded-full bg-purple-50 text-purple-800 font-bold text-[10px] border border-purple-200">
                  ✓ iPad Optimised
                </span>
              </div>

              <button
                type="button"
                className="w-full pill-btn-dark justify-center text-sm py-3 group-hover:scale-[1.01] transition-transform"
              >
                <AppStoreIcon className="w-4 h-4 text-white" />
                <span>Download on App Store</span>
                <ArrowRight className="w-4 h-4" />
              </button>
            </div>

          </div>
        </div>
      </section>

      {/* ─── Features Grid ────────────────────────────────────────── */}
      <section className="py-16 sm:py-24 bg-white">
        <div className="max-w-6xl mx-auto px-4 sm:px-8">
          <div className="text-center mb-12 space-y-3">
            <h2 className="text-3xl sm:text-4xl font-extrabold text-slate-950">
              Everything you need,{' '}
              <span className="text-emerald-700">in one app.</span>
            </h2>
            <p className="text-slate-500 text-sm sm:text-base max-w-lg mx-auto">
              Designed for both customers and businesses — permission-first, reward-powered, and built for Nigeria.
            </p>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
            {FEATURES.map((feature) => {
              const Icon = feature.icon;
              return (
                <div
                  key={feature.title}
                  className="card-white-floating p-6 space-y-3"
                >
                  <div className="w-10 h-10 rounded-[12px] bg-emerald-50 flex items-center justify-center">
                    <Icon className="w-5 h-5 text-emerald-700" />
                  </div>
                  <h3 className="font-extrabold text-slate-950 text-base">{feature.title}</h3>
                  <p className="text-slate-500 text-sm leading-relaxed">{feature.description}</p>
                </div>
              );
            })}
          </div>
        </div>
      </section>

      {/* ─── Social Proof / Testimonials ─────────────────────────── */}
      <section className="py-16 sm:py-24 bg-slate-950 text-white relative overflow-hidden">
        <div
          className="absolute inset-0 pointer-events-none"
          style={{
            background:
              'radial-gradient(ellipse 60% 50% at 80% 50%, rgba(134,245,84,0.1) 0%, transparent 70%)',
          }}
        />
        <div className="max-w-6xl mx-auto px-4 sm:px-8 relative z-10">
          <div className="text-center mb-12 space-y-3">
            <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-white/10 border border-white/20 text-lime-400 text-xs font-bold uppercase tracking-wider">
              <Users className="w-3.5 h-3.5" />
              <span>What Users Say</span>
            </div>
            <h2 className="text-3xl sm:text-4xl font-extrabold">
              Real people. Real{' '}
              <span className="text-lime-400">earnings.</span>
            </h2>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 gap-6">
            {TESTIMONIALS.map((t) => (
              <div
                key={t.name}
                className="p-6 rounded-[18px] bg-white/5 border border-white/10 space-y-4"
              >
                <div className="flex text-amber-400">
                  {Array.from({ length: t.rating }).map((_, i) => (
                    <Star key={i} className="w-4 h-4 fill-current" />
                  ))}
                </div>
                <p className="text-slate-300 text-sm leading-relaxed italic">
                  &ldquo;{t.quote}&rdquo;
                </p>
                <div>
                  <p className="font-extrabold text-white text-sm">{t.name}</p>
                  <p className="text-xs text-slate-500">{t.role}</p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ─── Final CTA Banner ────────────────────────────────────── */}
      <section className="py-16 sm:py-24 bg-white">
        <div className="max-w-3xl mx-auto px-4 sm:px-8 text-center space-y-8">
          <h2 className="text-3xl sm:text-5xl font-black text-slate-950 tracking-tight leading-tight">
            Start earning{' '}
            <span
              className="text-transparent bg-clip-text"
              style={{ backgroundImage: 'linear-gradient(135deg, #1E6F38, #86F554)' }}
            >
              today.
            </span>
          </h2>
          <p className="text-slate-500 text-base sm:text-lg max-w-md mx-auto">
            Join 100,000+ Nigerians already using NELO to earn from every business connection they make.
          </p>

          <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
            <button
              type="button"
              id="final-cta-android"
              className="pill-btn-dark py-4 px-8 text-sm font-black w-full sm:w-auto justify-center"
              onClick={() => { setPlatform('android'); window.scrollTo({ top: 0, behavior: 'smooth' }); }}
            >
              <PlayStoreIcon className="w-5 h-5" />
              <span>Google Play</span>
            </button>
            <button
              type="button"
              id="final-cta-ios"
              className="pill-btn-dark py-4 px-8 text-sm font-black w-full sm:w-auto justify-center"
              onClick={() => { setPlatform('ios'); window.scrollTo({ top: 0, behavior: 'smooth' }); }}
            >
              <AppStoreIcon className="w-5 h-5 text-white" />
              <span>App Store</span>
            </button>
          </div>

          <p className="text-xs text-slate-400">Free download · No hidden fees · Instant bank payouts</p>
        </div>
      </section>

      {/* ─── Real Footer ─────────────────────────────────────────── */}
      <Footer />

    </div>
  );
}
