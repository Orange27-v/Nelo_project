'use client';

import React from 'react';
import { ArrowRight, UserCheck, Building2, Check } from 'lucide-react';

interface RoleOverviewSectionProps {
  activeMode: 'customer' | 'business';
  setActiveMode: (mode: 'customer' | 'business') => void;
  onOpenDownloadModal: () => void;
}

/**
 * RoleOverviewSection Component.
 * Styled after relationship_rules.md with permission-based relationship copy.
 */
export default function RoleOverviewSection({ activeMode, setActiveMode, onOpenDownloadModal }: RoleOverviewSectionProps): React.JSX.Element {
  return (
    <section id="how-it-works" className="py-24 bg-slate-900 text-white relative overflow-hidden">
      
      {/* Background Glow Overlay */}
      <div className="absolute inset-0 bg-gradient-to-b from-slate-950 via-slate-900 to-slate-950 pointer-events-none" />
      <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[800px] h-[800px] bg-emerald-500/10 rounded-full blur-3xl pointer-events-none" />

      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12 relative z-10">
        
        {/* Section Header */}
        <div className="text-center max-w-3xl mx-auto space-y-4 mb-16">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-emerald-500/10 border border-emerald-500/20 text-emerald-400 text-xs font-bold uppercase tracking-wider">
            Dual-Sided Ecosystem
          </div>
          
          <h2 className="text-2xl sm:text-4xl lg:text-5xl font-extrabold text-white tracking-tight">
            Permission-Based Connections &amp; Rewards <br className="hidden sm:inline" />
            <span className="text-lime-400">Start Right Here.</span>
          </h2>
          
          <p className="text-slate-400 text-xs sm:text-base lg:text-lg">
            Whether you want to earn rewards by connecting with verified local businesses you choose or build a loyal, retained customer base, NELO makes it mutual.
          </p>

          {/* Interactive Role Selector Switcher */}
          <div className="pt-4 flex justify-center">
            <div className="bg-slate-800 p-1.5 rounded-full inline-flex border border-slate-700 max-w-full">
              <button
                type="button"
                onClick={() => setActiveMode('customer')}
                className={`flex items-center gap-1.5 sm:gap-2 px-3.5 py-2 sm:px-6 sm:py-2.5 rounded-full text-xs sm:text-sm font-bold transition-all ${
                  activeMode === 'customer'
                    ? 'bg-lime-400 text-slate-950 shadow-lg'
                    : 'text-slate-400 hover:text-white'
                }`}
              >
                <UserCheck className="w-3.5 h-3.5 sm:w-4 sm:h-4" />
                <span>Customer Side (Earn ₦25)</span>
              </button>
              
              <button
                type="button"
                onClick={() => setActiveMode('business')}
                className={`flex items-center gap-1.5 sm:gap-2 px-3.5 py-2 sm:px-6 sm:py-2.5 rounded-full text-xs sm:text-sm font-bold transition-all ${
                  activeMode === 'business'
                    ? 'bg-lime-400 text-slate-950 shadow-lg'
                    : 'text-slate-400 hover:text-white'
                }`}
              >
                <Building2 className="w-3.5 h-3.5 sm:w-4 sm:h-4" />
                <span>Business Side (Grow Leads)</span>
              </button>
            </div>
          </div>
        </div>

        {/* Product Cards Grid */}
        {activeMode === 'customer' ? (
          <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
            
            {/* Card 1: Category Selection */}
            <div className="bg-white text-slate-950 rounded-[15px] p-8 shadow-2xl flex flex-col justify-between hover:translate-y-[-6px] transition-transform duration-300">
              <div>
                <div className="inline-block px-3 py-1 bg-emerald-100 text-emerald-800 rounded-full text-xs font-extrabold uppercase mb-4">
                  Step 1: Interest Filters
                </div>
                <h3 className="text-2xl font-extrabold text-slate-900 mb-2">
                  Choose Categories
                </h3>
                <p className="text-slate-600 text-sm mb-6 leading-relaxed">
                  Select categories you genuinely care about — Fashion, Hair, Electronics, Real Estate, Food &amp; Dining, or Professional Services.
                </p>
                <ul className="space-y-2.5 text-xs font-bold text-slate-700 mb-8">
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>No unwanted or random spam</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Connect only with approved merchants</span>
                  </li>
                </ul>
              </div>

              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark w-full justify-between mt-4"
              >
                <span>Select Categories</span>
                <ArrowRight className="w-4 h-4 text-lime-400" />
              </button>
            </div>

            {/* Card 2: Mutual Contact Sync */}
            <div className="bg-white text-slate-950 rounded-[15px] p-8 shadow-2xl flex flex-col justify-between border-2 border-lime-400 hover:translate-y-[-6px] transition-transform duration-300 relative">
              <div className="absolute -top-3.5 right-6 bg-lime-400 text-slate-950 text-[11px] font-extrabold px-3 py-1 rounded-full uppercase tracking-wider">
                Fair Exchange
              </div>

              <div>
                <div className="inline-block px-3 py-1 bg-lime-100 text-slate-950 rounded-full text-xs font-extrabold uppercase mb-4">
                  Step 2: Connect &amp; Sync
                </div>
                <h3 className="text-2xl font-extrabold text-slate-900 mb-2">
                  Mutual Exchange
                </h3>
                <p className="text-slate-600 text-sm mb-6 leading-relaxed">
                  Connect 1-by-1 or bulk sync with verified businesses. Both parties save each other’s contact details seamlessly.
                </p>
                <ul className="space-y-2.5 text-xs font-bold text-slate-700 mb-8">
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>2-Way Mutual Visibility</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Verified Phone Security</span>
                  </li>
                </ul>
              </div>

              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark w-full justify-between mt-4"
              >
                <span>Start Mutual Connection</span>
                <ArrowRight className="w-4 h-4 text-lime-400" />
              </button>
            </div>

            {/* Card 3: Retained Rewards */}
            <div className="bg-white text-slate-950 rounded-[15px] p-8 shadow-2xl flex flex-col justify-between hover:translate-y-[-6px] transition-transform duration-300">
              <div>
                <div className="inline-block px-3 py-1 bg-emerald-100 text-emerald-800 rounded-full text-xs font-extrabold uppercase mb-4">
                  Step 3: Retained Rewards
                </div>
                <h3 className="text-2xl font-extrabold text-slate-900 mb-2">
                  Earn ₦25 Reward
                </h3>
                <p className="text-slate-600 text-sm mb-6 leading-relaxed">
                  Earn ₦25 for every connection that holds. Rewards clear to your wallet balance for bank transfer or airtime.
                </p>
                <ul className="space-y-2.5 text-xs font-bold text-slate-700 mb-8">
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Real-time wallet updates</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Consented relationship retention</span>
                  </li>
                </ul>
              </div>

              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark w-full justify-between mt-4"
              >
                <span>View Rewards</span>
                <ArrowRight className="w-4 h-4 text-lime-400" />
              </button>
            </div>

          </div>
        ) : (
          /* Business Mode Cards Grid */
          <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
            
            {/* Business Card 1: Pay Per Sync */}
            <div className="bg-white text-slate-950 rounded-[15px] p-8 shadow-2xl flex flex-col justify-between hover:translate-y-[-6px] transition-transform duration-300">
              <div>
                <div className="inline-block px-3 py-1 bg-slate-100 text-slate-800 rounded-full text-xs font-extrabold uppercase mb-4">
                  Pay-As-You-Connect
                </div>
                <h3 className="text-2xl font-extrabold text-slate-900 mb-2">
                  ₦36 Per Connection
                </h3>
                <p className="text-slate-600 text-sm mb-6 leading-relaxed">
                  No subscription required. Pay ₦36 per connection (₦25 customer reward + ₦11 platform fee).
                </p>
                <ul className="space-y-2.5 text-xs font-bold text-slate-700 mb-8">
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Target by location &amp; state</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>100% active verified users</span>
                  </li>
                </ul>
              </div>

              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark w-full justify-between mt-4"
              >
                <span>Filter Audiences</span>
                <ArrowRight className="w-4 h-4 text-lime-400" />
              </button>
            </div>

            {/* Business Card 2: Status Video Ads */}
            <div className="bg-white text-slate-950 rounded-[15px] p-8 shadow-2xl flex flex-col justify-between border-2 border-lime-400 hover:translate-y-[-6px] transition-transform duration-300 relative">
              <div className="absolute -top-3.5 right-6 bg-lime-400 text-slate-950 text-[11px] font-extrabold px-3 py-1 rounded-full uppercase tracking-wider">
                High Engagement
              </div>

              <div>
                <div className="inline-block px-3 py-1 bg-lime-100 text-slate-950 rounded-full text-xs font-extrabold uppercase mb-4">
                  Reels &amp; Timeline
                </div>
                <h3 className="text-2xl font-extrabold text-slate-900 mb-2">
                  Status Video Ads
                </h3>
                <p className="text-slate-600 text-sm mb-6 leading-relaxed">
                  Post short video promos. Free posts last 1 hour, or boost video posts for 24-hour pinned placement.
                </p>
                <ul className="space-y-2.5 text-xs font-bold text-slate-700 mb-8">
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Direct click-to-connect button</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Full viewer &amp; engagement analytics</span>
                  </li>
                </ul>
              </div>

              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark w-full justify-between mt-4"
              >
                <span>Post Video Ad</span>
                <ArrowRight className="w-4 h-4 text-lime-400" />
              </button>
            </div>

            {/* Business Card 3: Verification Badges */}
            <div className="bg-white text-slate-950 rounded-[15px] p-8 shadow-2xl flex flex-col justify-between hover:translate-y-[-6px] transition-transform duration-300">
              <div>
                <div className="inline-block px-3 py-1 bg-emerald-100 text-emerald-800 rounded-full text-xs font-extrabold uppercase mb-4">
                  Trust &amp; Credibility
                </div>
                <h3 className="text-2xl font-extrabold text-slate-900 mb-2">
                  Verification Badges
                </h3>
                <p className="text-slate-600 text-sm mb-6 leading-relaxed">
                  Get a Free standard verification tag or upgrade to Pro Gold and Enterprise badges to maximize trust and conversion.
                </p>
                <ul className="space-y-2.5 text-xs font-bold text-slate-700 mb-8">
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Priority listing in Discover</span>
                  </li>
                  <li className="flex items-center gap-2">
                    <Check className="w-4 h-4 text-emerald-600" />
                    <span>Higher customer conversion rate</span>
                  </li>
                </ul>
              </div>

              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-dark w-full justify-between mt-4"
              >
                <span>Get Verified</span>
                <ArrowRight className="w-4 h-4 text-lime-400" />
              </button>
            </div>

          </div>
        )}

      </div>
    </section>
  );
}
