'use client';

import React, { useState, useEffect } from 'react';
import {
  Play,
  Heart,
  Eye,
  CheckCircle2,
  Clock,
  VolumeX,
  Volume2,
  TrendingUp,
  Zap,
  Users,
  ArrowRight,
  Video,
  BarChart2,
} from 'lucide-react';

interface ReelsShowcaseProps {
  onOpenDownloadModal: () => void;
}

interface ReelItem {
  id: string;
  businessName: string;
  category: string;
  tagline: string;
  views: string;
  likes: number;
  syncs: number;
  durationTag: string;
  isVerified: boolean;
  accent: string;
  accentDim: string;
  emoji: string;
  videoText: string;
}

const REELS: ReelItem[] = [
  {
    id: 'reel-1',
    businessName: 'Luxe Couture Lagos',
    category: 'Fashion & Apparel',
    tagline: 'New Ankara designs & bespoke dresses tailored in 24 hours — tap to connect!',
    views: '4.2K',
    likes: 384,
    syncs: 142,
    durationTag: '24h Pinned',
    isVerified: true,
    accent: '#A78BFA',
    accentDim: 'rgba(167,139,250,0.12)',
    emoji: '✨',
    videoText: 'New Arrivals — 2026 Collection',
  },
  {
    id: 'reel-2',
    businessName: 'Glow Up Hair Clinic',
    category: 'Hair & Beauty',
    tagline: '100% Raw Virgin wigs — import sale. Get 20% off your first verified connection!',
    views: '2.8K',
    likes: 215,
    syncs: 98,
    durationTag: '24h Pro Video',
    isVerified: true,
    accent: '#F472B6',
    accentDim: 'rgba(244,114,182,0.12)',
    emoji: '💇‍♀️',
    videoText: 'Virgin Hair Showcase',
  },
  {
    id: 'reel-3',
    businessName: 'TechVault Gadgets',
    category: 'Electronics',
    tagline: 'Refurbished iPhones & MacBooks with 1-year warranty. Limited units.',
    views: '6.1K',
    likes: 512,
    syncs: 230,
    durationTag: 'Boosted Ad',
    isVerified: false,
    accent: '#38BDF8',
    accentDim: 'rgba(56,189,248,0.12)',
    emoji: '📱',
    videoText: 'Tech Accessories Unboxing',
  },
];

const PLATFORM_STATS = [
  { icon: Video, value: '12K+', label: 'Daily Status Posts', accent: '#86F554' },
  { icon: Eye, value: '380K', label: 'Daily Video Views', accent: '#A78BFA' },
  { icon: Users, value: '100K+', label: 'Active Connections', accent: '#38BDF8' },
  { icon: TrendingUp, value: '67%', label: 'Connection Rate', accent: '#F472B6' },
];

/**
 * ReelsShowcase — Reimagined Short-Form Video Marketing section.
 * Premium dark layout with vertical phone feed mockup, reel selector,
 * live analytics panel, and platform stats grid.
 */
export default function ReelsShowcase({ onOpenDownloadModal }: ReelsShowcaseProps): React.JSX.Element {
  const [activeIndex, setActiveIndex] = useState<number>(0);
  const [likedMap, setLikedMap] = useState<Record<string, boolean>>({});
  const [isMuted, setIsMuted] = useState<boolean>(true);
  const [autoRotate, setAutoRotate] = useState<boolean>(true);

  // Auto-rotate reels every 4s
  useEffect(() => {
    if (!autoRotate) return;
    const timer = setInterval(() => {
      setActiveIndex((prev) => (prev + 1) % REELS.length);
    }, 4000);
    return () => clearInterval(timer);
  }, [autoRotate]);

  const reel = REELS[activeIndex];

  const handleSelectReel = (i: number): void => {
    setActiveIndex(i);
    setAutoRotate(false); // pause auto-rotate on manual selection
  };

  const handleToggleLike = (): void => {
    setLikedMap((prev) => ({ ...prev, [reel.id]: !prev[reel.id] }));
  };

  const liveConnections = reel.syncs + (likedMap[reel.id] ? 1 : 0);

  return (
    <section
      id="reels-feed"
      className="relative py-20 sm:py-28 lg:py-32 overflow-hidden"
      style={{ backgroundColor: '#060B14' }}
    >
      {/* ── Ambient background glows ── */}
      <div
        className="absolute top-0 left-1/2 -translate-x-1/2 w-[800px] h-[400px] rounded-full blur-3xl opacity-20 pointer-events-none"
        style={{ background: `radial-gradient(ellipse, ${reel.accent} 0%, transparent 70%)`, transition: 'background 0.8s ease' }}
      />
      <div className="absolute bottom-0 left-0 w-72 h-72 rounded-full blur-3xl opacity-10 pointer-events-none" style={{ backgroundColor: '#86F554' }} />
      <div className="absolute bottom-0 right-0 w-72 h-72 rounded-full blur-3xl opacity-10 pointer-events-none" style={{ backgroundColor: '#A78BFA' }} />

      <div className="relative z-10 max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12">

        {/* ── Header ── */}
        <div className="text-center max-w-3xl mx-auto mb-16 space-y-5">
          <div
            className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full border text-xs font-bold uppercase tracking-wider"
            style={{ backgroundColor: 'rgba(134,245,84,0.08)', borderColor: 'rgba(134,245,84,0.25)', color: '#86F554' }}
          >
            <Video className="w-3.5 h-3.5" />
            <span>Short-Form Video Marketing</span>
          </div>

          <h2 className="text-3xl sm:text-5xl lg:text-6xl font-black tracking-tight text-white leading-[1.1]">
            Your ad plays.{' '}
            <span
              className="text-transparent bg-clip-text"
              style={{ backgroundImage: 'linear-gradient(135deg, #86F554 0%, #5CB770 100%)' }}
            >
              Customers connect.
            </span>
          </h2>

          <p className="text-slate-400 text-sm sm:text-lg leading-relaxed max-w-2xl mx-auto">
            Merchants post 24-hour status videos that appear in their verified customers&apos; feeds.
            Viewers tap <strong className="text-white">Connect</strong> directly from the video — zero friction, zero spam.
          </p>
        </div>

        {/* ── Platform Stats Row ── */}
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-4 mb-16">
          {PLATFORM_STATS.map((stat) => {
            const Icon = stat.icon;
            return (
              <div
                key={stat.label}
                className="rounded-[15px] p-4 sm:p-5 border text-center space-y-2"
                style={{ backgroundColor: 'rgba(255,255,255,0.03)', borderColor: 'rgba(255,255,255,0.07)' }}
              >
                <div
                  className="w-9 h-9 rounded-[10px] mx-auto flex items-center justify-center"
                  style={{ backgroundColor: `${stat.accent}18` }}
                >
                  <Icon className="w-4 h-4" style={{ color: stat.accent }} />
                </div>
                <p className="text-2xl font-black text-white" style={{ color: stat.accent }}>{stat.value}</p>
                <p className="text-[11px] font-semibold text-slate-500 leading-tight">{stat.label}</p>
              </div>
            );
          })}
        </div>

        {/* ── Main Two-Column Layout ── */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-16 items-start">

          {/* ─ Left: Phone Feed Mockup ─ */}
          <div className="lg:col-span-5 flex justify-center">
            <div className="relative">

              {/* Glow ring behind phone */}
              <div
                className="absolute -inset-4 rounded-[44px] blur-2xl opacity-25 pointer-events-none transition-all duration-700"
                style={{ backgroundColor: reel.accent }}
              />

              {/* Phone shell */}
              <div
                className="relative w-[270px] sm:w-[300px] rounded-[36px] overflow-hidden shadow-2xl"
                style={{ backgroundColor: '#0D1420', border: '1.5px solid rgba(255,255,255,0.08)' }}
              >
                {/* Status bar */}
                <div className="flex items-center justify-between px-5 pt-3 pb-1">
                  <span className="text-white text-[11px] font-bold">9:41</span>
                  <div className="w-20 h-5 rounded-full bg-black" />
                  <span className="text-white text-[10px] font-semibold">●●●</span>
                </div>

                {/* App top bar */}
                <div
                  className="flex items-center justify-between px-4 py-2.5 border-b"
                  style={{ borderColor: 'rgba(255,255,255,0.06)' }}
                >
                  <div className="flex items-center gap-2">
                    <div className="w-6 h-6 rounded-lg flex items-center justify-center" style={{ backgroundColor: '#86F554' }}>
                      <Play className="w-3 h-3 text-slate-950 fill-current" />
                    </div>
                    <span className="text-white text-sm font-black tracking-tight">NELO</span>
                  </div>
                  <div className="flex items-center gap-1">
                    <div className="w-1.5 h-1.5 rounded-full animate-pulse" style={{ backgroundColor: '#86F554' }} />
                    <span className="text-[10px] font-bold" style={{ color: '#86F554' }}>LIVE FEED</span>
                  </div>
                </div>

                {/* Video area */}
                <div className="relative" style={{ height: '380px' }}>
                  {/* Gradient video bg — transitions with active reel */}
                  <div
                    className="absolute inset-0 transition-all duration-700"
                    style={{
                      background: `linear-gradient(160deg, ${reel.accent}33 0%, #060B14 70%)`,
                    }}
                  />

                  {/* Progress bars (stories-style) */}
                  <div className="absolute top-3 left-3 right-3 flex gap-1 z-20">
                    {REELS.map((r, i) => (
                      <div key={r.id} className="flex-1 h-0.5 rounded-full overflow-hidden" style={{ backgroundColor: 'rgba(255,255,255,0.2)' }}>
                        <div
                          className="h-full rounded-full transition-all"
                          style={{
                            width: i < activeIndex ? '100%' : i === activeIndex ? '60%' : '0%',
                            backgroundColor: reel.accent,
                          }}
                        />
                      </div>
                    ))}
                  </div>

                  {/* Top controls */}
                  <div className="absolute top-8 left-3 right-3 flex items-center justify-between z-20">
                    <div
                      className="flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[10px] font-bold text-white backdrop-blur-md"
                      style={{ backgroundColor: 'rgba(0,0,0,0.45)' }}
                    >
                      <Clock className="w-3 h-3" style={{ color: reel.accent }} />
                      <span>{reel.durationTag}</span>
                    </div>
                    <button
                      type="button"
                      onClick={() => setIsMuted((m) => !m)}
                      className="w-7 h-7 rounded-full flex items-center justify-center backdrop-blur-md text-white"
                      style={{ backgroundColor: 'rgba(0,0,0,0.45)' }}
                    >
                      {isMuted ? <VolumeX className="w-3.5 h-3.5" /> : <Volume2 className="w-3.5 h-3.5" />}
                    </button>
                  </div>

                  {/* Center play indicator */}
                  <div className="absolute inset-0 flex flex-col items-center justify-center gap-3 z-10">
                    <div
                      className="w-14 h-14 rounded-full flex items-center justify-center backdrop-blur-md"
                      style={{ backgroundColor: `${reel.accent}30`, border: `1.5px solid ${reel.accent}60` }}
                    >
                      <Play className="w-6 h-6 fill-current" style={{ color: reel.accent }} />
                    </div>
                    <p className="text-white text-sm font-extrabold text-center px-6 drop-shadow-sm leading-tight">
                      {reel.emoji} {reel.videoText}
                    </p>
                  </div>

                  {/* Right action rail */}
                  <div className="absolute right-3 bottom-20 flex flex-col items-center gap-4 z-20">
                    <button
                      type="button"
                      onClick={handleToggleLike}
                      className="flex flex-col items-center gap-1"
                    >
                      <div
                        className="w-9 h-9 rounded-full flex items-center justify-center backdrop-blur-md"
                        style={{ backgroundColor: 'rgba(0,0,0,0.45)' }}
                      >
                        <Heart
                          className="w-4 h-4"
                          style={{ color: likedMap[reel.id] ? '#F472B6' : 'white', fill: likedMap[reel.id] ? '#F472B6' : 'transparent' }}
                        />
                      </div>
                      <span className="text-[9px] text-white font-bold">
                        {reel.likes + (likedMap[reel.id] ? 1 : 0)}
                      </span>
                    </button>

                    <div className="flex flex-col items-center gap-1">
                      <div
                        className="w-9 h-9 rounded-full flex items-center justify-center backdrop-blur-md"
                        style={{ backgroundColor: 'rgba(0,0,0,0.45)' }}
                      >
                        <Eye className="w-4 h-4 text-white" />
                      </div>
                      <span className="text-[9px] text-white font-bold">{reel.views}</span>
                    </div>
                  </div>

                  {/* Bottom info overlay */}
                  <div className="absolute bottom-0 left-0 right-0 z-20 p-4 space-y-2.5" style={{ background: 'linear-gradient(to top, rgba(0,0,0,0.85) 0%, transparent 100%)' }}>
                    <div className="flex items-center gap-1.5">
                      <span className="text-white text-sm font-extrabold leading-tight">{reel.businessName}</span>
                      {reel.isVerified && (
                        <CheckCircle2 className="w-4 h-4 shrink-0" style={{ color: reel.accent }} />
                      )}
                    </div>
                    <p className="text-[11px] text-slate-300 leading-snug line-clamp-2">{reel.tagline}</p>
                    <button
                      type="button"
                      onClick={onOpenDownloadModal}
                      className="w-full py-2.5 rounded-[10px] text-xs font-black flex items-center justify-center gap-1.5 transition-transform hover:scale-[1.02]"
                      style={{ backgroundColor: reel.accent, color: '#060B14' }}
                    >
                      <Zap className="w-3.5 h-3.5" />
                      <span>Connect Now</span>
                    </button>
                  </div>
                </div>
              </div>

              {/* Floating connection badge */}
              <div
                className="absolute -right-5 top-20 rounded-[12px] px-3 py-2.5 shadow-2xl space-y-0.5 animate-float"
                style={{ backgroundColor: '#111827', border: '1px solid rgba(134,245,84,0.2)' }}
              >
                <div className="flex items-center gap-2">
                  <div className="w-1.5 h-1.5 rounded-full animate-pulse" style={{ backgroundColor: '#86F554' }} />
                  <span className="text-[10px] font-black text-white">{liveConnections} new connections</span>
                </div>
                <p className="text-[9px] text-slate-500">from this video today</p>
              </div>
            </div>
          </div>

          {/* ─ Right: Reel selector + Analytics ─ */}
          <div className="lg:col-span-7 space-y-6">

            {/* Reel selector */}
            <div className="space-y-2">
              <p className="text-[11px] font-bold text-slate-500 uppercase tracking-widest pl-1">
                Live Campaign Feed
              </p>
              <div className="flex flex-col gap-3">
                {REELS.map((r, i) => {
                  const isActive = activeIndex === i;
                  return (
                    <button
                      key={r.id}
                      id={r.id}
                      type="button"
                      onClick={() => handleSelectReel(i)}
                      className="p-4 rounded-[15px] border text-left transition-all flex items-center gap-4 group"
                      style={{
                        backgroundColor: isActive ? 'rgba(255,255,255,0.05)' : 'rgba(255,255,255,0.02)',
                        borderColor: isActive ? r.accent : 'rgba(255,255,255,0.07)',
                        boxShadow: isActive ? `0 0 0 1px ${r.accent}30` : 'none',
                      }}
                    >
                      {/* Thumbnail */}
                      <div
                        className="w-14 h-14 rounded-[12px] shrink-0 flex items-center justify-center text-xl"
                        style={{ backgroundColor: `${r.accent}18`, border: `1px solid ${r.accent}30` }}
                      >
                        {r.emoji}
                      </div>

                      {/* Info */}
                      <div className="flex-1 min-w-0">
                        <div className="flex items-center gap-1.5 mb-0.5">
                          <span className="font-extrabold text-sm text-white truncate">{r.businessName}</span>
                          {r.isVerified && <CheckCircle2 className="w-3.5 h-3.5 shrink-0" style={{ color: r.accent }} />}
                        </div>
                        <p className="text-xs text-slate-500 truncate">{r.category} · {r.durationTag}</p>
                      </div>

                      {/* Stats */}
                      <div className="text-right shrink-0 space-y-1">
                        <p
                          className="text-sm font-black"
                          style={{ color: r.accent }}
                        >
                          {r.syncs}
                        </p>
                        <p className="text-[9px] text-slate-600 font-semibold uppercase tracking-wide">connections</p>
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>

            {/* Analytics Panel */}
            <div
              className="rounded-[18px] p-5 sm:p-6 space-y-5 border"
              style={{ backgroundColor: 'rgba(255,255,255,0.025)', borderColor: 'rgba(255,255,255,0.07)' }}
            >
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-2">
                  <BarChart2 className="w-4 h-4" style={{ color: reel.accent }} />
                  <span className="font-bold text-white text-sm">Campaign Analytics</span>
                </div>
                <span
                  className="text-[10px] font-bold px-2.5 py-1 rounded-full"
                  style={{ backgroundColor: `${reel.accent}18`, color: reel.accent, border: `1px solid ${reel.accent}30` }}
                >
                  Live
                </span>
              </div>

              {/* Metrics */}
              <div className="grid grid-cols-3 gap-3">
                {[
                  { label: 'Video Views', value: reel.views, icon: Eye, color: reel.accent },
                  { label: 'Likes', value: String(reel.likes + (likedMap[reel.id] ? 1 : 0)), icon: Heart, color: '#F472B6' },
                  { label: 'New Customers', value: String(liveConnections), icon: Users, color: '#86F554' },
                ].map((m) => {
                  const Icon = m.icon;
                  return (
                    <div
                      key={m.label}
                      className="rounded-[12px] p-3 sm:p-4 text-center space-y-1.5"
                      style={{ backgroundColor: 'rgba(255,255,255,0.03)', border: '1px solid rgba(255,255,255,0.06)' }}
                    >
                      <Icon className="w-4 h-4 mx-auto" style={{ color: m.color }} />
                      <p className="text-lg sm:text-xl font-black text-white">{m.value}</p>
                      <p className="text-[10px] text-slate-500 font-semibold leading-tight">{m.label}</p>
                    </div>
                  );
                })}
              </div>

              {/* Cost breakdown */}
              <div
                className="rounded-[12px] p-4 space-y-3"
                style={{ backgroundColor: 'rgba(255,255,255,0.03)', border: '1px solid rgba(255,255,255,0.06)' }}
              >
                <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">Ad Cost Breakdown</p>
                <div className="space-y-2">
                  {[
                    { label: 'Customer payout (₦25 × connections)', value: `₦${liveConnections * 25}`, color: '#86F554' },
                    { label: 'Platform hosting fee', value: `₦${liveConnections * 11}`, color: reel.accent },
                    { label: 'Total campaign spend', value: `₦${liveConnections * 36}`, color: 'white', bold: true },
                  ].map((row) => (
                    <div key={row.label} className="flex items-center justify-between">
                      <span className="text-xs text-slate-500">{row.label}</span>
                      <span
                        className="text-xs font-extrabold"
                        style={{ color: row.color, fontWeight: row.bold ? 900 : 700 }}
                      >
                        {row.value}
                      </span>
                    </div>
                  ))}
                </div>
              </div>

              <button
                type="button"
                id="reels-cta"
                onClick={onOpenDownloadModal}
                className="w-full py-3.5 rounded-[12px] text-sm font-black flex items-center justify-center gap-2 transition-all hover:brightness-110 hover:scale-[1.01]"
                style={{ backgroundColor: '#86F554', color: '#060B14' }}
              >
                <span>Start a Video Campaign</span>
                <ArrowRight className="w-4 h-4" />
              </button>
            </div>

          </div>
        </div>
      </div>
    </section>
  );
}
