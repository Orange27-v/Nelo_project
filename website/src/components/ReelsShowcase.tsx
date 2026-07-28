'use client';

import React, { useState } from 'react';
import { Play, Heart, Eye, RefreshCw, Sparkles, CheckCircle2, Clock, Volume2, VolumeX } from 'lucide-react';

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
  gradientBg: string;
  videoPlaceholderText: string;
}

const sampleReels: ReelItem[] = [
  {
    id: 'reel-1',
    businessName: 'Luxe Couture Lagos',
    category: 'Fashion & Apparel',
    tagline: 'New Ankara designs & bespoke dresses tailored in 24 hours!',
    views: '4.2K',
    likes: 384,
    syncs: 142,
    durationTag: '24h Pinned Ad',
    isVerified: true,
    gradientBg: 'from-purple-900 via-indigo-900 to-slate-900',
    videoPlaceholderText: '✨ New Arrivals 2026 Collection'
  },
  {
    id: 'reel-2',
    businessName: 'Glow Up Hair Clinic',
    category: 'Hair & Beauty',
    tagline: '100% Raw Virgin wigs import sale — get 20% off your first connection!',
    views: '2.8K',
    likes: 215,
    syncs: 98,
    durationTag: '24h Pro Video',
    isVerified: true,
    gradientBg: 'from-pink-900 via-rose-900 to-slate-900',
    videoPlaceholderText: '💇‍♀️ Virgin Hair Showcase'
  },
  {
    id: 'reel-3',
    businessName: 'TechVault Gadgets',
    category: 'Electronics',
    tagline: 'Refurbished iPhones & MacBooks with 1-year warranty.',
    views: '6.1K',
    likes: 512,
    syncs: 230,
    durationTag: '1h Free Post',
    isVerified: false,
    gradientBg: 'from-blue-900 via-cyan-900 to-slate-900',
    videoPlaceholderText: '📱 Tech Accessories Unboxing'
  }
];

/**
 * ReelsShowcase Component.
 * Interactive vertical video status timeline preview (TikTok / Reel style) as specified in doc.md.
 */
export default function ReelsShowcase({ onOpenDownloadModal }: ReelsShowcaseProps): React.JSX.Element {
  const [activeReelIndex, setActiveReelIndex] = useState<number>(0);
  const [likedMap, setLikedMap] = useState<Record<string, boolean>>({});
  const [isMuted, setIsMuted] = useState<boolean>(true);

  const activeReel = sampleReels[activeReelIndex];

  const handleToggleLike = (id: string): void => {
    setLikedMap((prev) => ({
      ...prev,
      [id]: !prev[id]
    }));
  };

  return (
    <section id="reels-feed" className="py-24 bg-slate-950 text-white relative overflow-hidden">
      
      {/* Background Ambient Glow */}
      <div className="absolute top-0 right-0 w-96 h-96 bg-lime-400/10 rounded-full blur-3xl pointer-events-none" />
      <div className="absolute bottom-0 left-0 w-96 h-96 bg-emerald-500/10 rounded-full blur-3xl pointer-events-none" />

      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12 relative z-10">
        
        {/* Header */}
        <div className="text-center max-w-3xl mx-auto space-y-4 mb-16">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-lime-400/10 border border-lime-400/20 text-lime-400 text-xs font-bold uppercase tracking-wider">
            <Sparkles className="w-3.5 h-3.5" />
            <span>Short-Form Video Marketing</span>
          </div>

          <h2 className="text-2xl sm:text-4xl lg:text-5xl font-extrabold text-white tracking-tight">
            Status Video Timeline &amp; <br className="hidden sm:inline" />
            <span className="text-lime-400">Direct Click-To-Connect Ads</span>
          </h2>
          
          <p className="text-slate-400 text-xs sm:text-base lg:text-lg">
            Businesses showcase products via short video stories. Customers watch, like, share, and connect directly with merchants straight from the video player.
          </p>
        </div>

        {/* Interactive Reels Mockup Layout */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 items-center">
          
          {/* Mobile Video Feed Frame Simulator (Left 5 Columns) */}
          <div className="lg:col-span-5 flex justify-center">
            <div className="relative w-full max-w-[340px] h-[600px] rounded-[15px] bg-slate-900 border-8 border-slate-800 shadow-2xl overflow-hidden flex flex-col justify-between p-6">
              
              {/* Simulated Video Background Gradient */}
              <div className={`absolute inset-0 bg-gradient-to-b ${activeReel.gradientBg} opacity-90 transition-all duration-500`} />
              
              {/* Video Overlay Content */}
              <div className="relative z-10 flex justify-between items-center text-xs font-bold">
                <span className="bg-black/50 backdrop-blur-md px-3 py-1 rounded-full text-white flex items-center gap-1.5">
                  <Clock className="w-3 h-3 text-lime-400" />
                  {activeReel.durationTag}
                </span>

                <button
                  type="button"
                  onClick={() => setIsMuted(!isMuted)}
                  className="w-8 h-8 rounded-full bg-black/50 backdrop-blur-md flex items-center justify-center text-white"
                >
                  {isMuted ? <VolumeX className="w-4 h-4" /> : <Volume2 className="w-4 h-4" />}
                </button>
              </div>

              {/* Video Center Placeholder Graphic */}
              <div className="relative z-10 text-center space-y-3 my-auto">
                <div className="w-16 h-16 rounded-full bg-white/20 backdrop-blur-md mx-auto flex items-center justify-center text-white animate-pulse">
                  <Play className="w-8 h-8 fill-current translate-x-0.5" />
                </div>
                <p className="font-extrabold text-lg text-white drop-shadow-md">
                  {activeReel.videoPlaceholderText}
                </p>
              </div>

              {/* Video Bottom Details & Actions */}
              <div className="relative z-10 space-y-4">
                
                {/* Business Info Header */}
                <div className="space-y-1">
                  <div className="flex items-center gap-2">
                    <span className="font-extrabold text-base text-white">
                      {activeReel.businessName}
                    </span>
                    {activeReel.isVerified && (
                      <CheckCircle2 className="w-4 h-4 text-lime-400 fill-current text-slate-900" />
                    )}
                  </div>
                  <p className="text-xs text-slate-200 line-clamp-2">
                    {activeReel.tagline}
                  </p>
                </div>

                {/* Video Metrics Bar & Connect Button */}
                <div className="flex items-center justify-between gap-3 pt-2">
                  
                  {/* Action Icons */}
                  <div className="flex items-center gap-3 text-xs font-bold">
                    <button
                      type="button"
                      onClick={() => handleToggleLike(activeReel.id)}
                      className="flex items-center gap-1 bg-black/40 backdrop-blur-md px-2.5 py-1.5 rounded-full text-white hover:bg-black/60 transition"
                    >
                      <Heart 
                        className={`w-4 h-4 ${
                          likedMap[activeReel.id] ? 'text-red-500 fill-current' : 'text-white'
                        }`} 
                      />
                      <span>
                        {activeReel.likes + (likedMap[activeReel.id] ? 1 : 0)}
                      </span>
                    </button>

                    <div className="flex items-center gap-1 bg-black/40 backdrop-blur-md px-2.5 py-1.5 rounded-full text-white">
                      <Eye className="w-4 h-4 text-slate-300" />
                      <span>{activeReel.views}</span>
                    </div>
                  </div>

                  {/* Direct Connect CTA */}
                  <button
                    type="button"
                    onClick={onOpenDownloadModal}
                    className="pill-btn-lime text-xs px-4 py-2 font-extrabold flex items-center gap-1.5 shadow-lg"
                  >
                    <RefreshCw className="w-3.5 h-3.5" />
                    <span>Connect Now</span>
                  </button>
                </div>

              </div>

            </div>
          </div>

          {/* Right Column: Reel Features & Analytics Description (Right 7 Columns) */}
          <div className="lg:col-span-7 space-y-8">
            
            {/* Reel Selection Tabs */}
            <div className="space-y-3">
              <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">
                Select Featured Reel Campaign:
              </p>
              <div className="flex flex-col gap-3">
                {sampleReels.map((reel, index) => (
                  <button
                    key={reel.id}
                    type="button"
                    onClick={() => setActiveReelIndex(index)}
                    className={`p-4 rounded-[15px] border text-left transition-all flex items-center justify-between ${
                      activeReelIndex === index
                        ? 'bg-slate-900 border-lime-400 text-white shadow-xl'
                        : 'bg-slate-900/50 border-slate-800 text-slate-400 hover:border-slate-700'
                    }`}
                  >
                    <div className="flex items-center gap-3">
                      <div className={`w-10 h-10 rounded-[15px] bg-gradient-to-br ${reel.gradientBg} flex items-center justify-center font-bold text-white text-xs`}>
                        #{index + 1}
                      </div>
                      <div>
                        <p className="font-extrabold text-sm text-white">
                          {reel.businessName}
                        </p>
                        <p className="text-xs text-slate-400">
                          {reel.category} • {reel.durationTag}
                        </p>
                      </div>
                    </div>

                    <span className="text-xs font-extrabold text-lime-400 bg-lime-400/10 px-3 py-1 rounded-full border border-lime-400/20">
                      {reel.syncs} Connections
                    </span>
                  </button>
                ))}
              </div>
            </div>

            {/* Merchant Analytics Snapshot Box */}
            <div className="p-6 rounded-[15px] bg-slate-900/80 border border-slate-800 space-y-4">
              <h4 className="font-bold text-white text-base flex items-center gap-2">
                <Sparkles className="w-4 h-4 text-lime-400" />
                <span>Real-Time Merchant Video Analytics</span>
              </h4>

              <div className="grid grid-cols-3 gap-4 text-center">
                <div className="p-3 rounded-[15px] bg-slate-950 border border-slate-800">
                  <p className="text-xs text-slate-400">Views 👀</p>
                  <p className="text-xl font-extrabold text-white mt-1">
                    {activeReel.views}
                  </p>
                </div>
                <div className="p-3 rounded-[15px] bg-slate-950 border border-slate-800">
                  <p className="text-xs text-slate-400">Likes ❤️</p>
                  <p className="text-xl font-extrabold text-white mt-1">
                    {activeReel.likes}
                  </p>
                </div>
                <div className="p-3 rounded-[15px] bg-slate-950 border border-slate-800">
                  <p className="text-xs text-slate-400">Connections 🔗</p>
                  <p className="text-xl font-extrabold text-lime-400 mt-1">
                    {activeReel.syncs}
                  </p>
                </div>
              </div>
            </div>

          </div>

        </div>

      </div>
    </section>
  );
}
