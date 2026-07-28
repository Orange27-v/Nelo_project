'use client';

import React from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight, ShieldCheck, Lock, FileText, Scale, CheckCircle2 } from 'lucide-react';

interface FooterProps {
  onOpenDownloadModal?: () => void;
}

/**
 * Complete Redesigned Footer Component.
 * Obsidian dark theme with explicit Privacy Policy and Terms & Conditions legal governance links.
 * Aligned with the top section container width (max-w-[1480px]).
 */
export default function Footer({ onOpenDownloadModal = () => {} }: FooterProps): React.JSX.Element {
  return (
    <footer className="bg-slate-950 text-white border-t border-slate-800/80 pt-16 pb-12">
      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12">
        
        {/* Main Footer Grid Layout */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-12 gap-10 lg:gap-12 pb-12 border-b border-slate-800/80">
          
          {/* Column 1: Brand & Mission Pitch (4 cols) */}
          <div className="lg:col-span-4 space-y-5">
            <Link href="/" className="flex items-center gap-3 text-decoration-none group">
              <div className="relative w-10 h-10 transition-transform duration-300 group-hover:scale-105">
                <Image 
                  src="/logo.svg" 
                  alt="NELO Logo" 
                  fill 
                  className="object-contain"
                  priority
                />
              </div>
              <div className="flex flex-col">
                <span className="font-black text-2xl tracking-tight text-white leading-none">
                  NELO
                </span>
                <span className="text-[10px] font-bold text-lime-400 tracking-wider uppercase mt-0.5">
                  Marketplace
                </span>
              </div>
            </Link>

            <p className="text-slate-400 text-xs sm:text-sm leading-relaxed font-medium">
              The permission-based customer relationship platform. Connect with local businesses you choose, exchange verified contacts fairly, and earn ₦25 rewards for retained relationships.
            </p>

            {/* Micro Badges */}
            <div className="pt-1 flex flex-wrap items-center gap-3 text-[11px] font-bold text-slate-300">
              <div className="flex items-center gap-1.5 bg-slate-900 px-3 py-1.5 rounded-full border border-slate-800">
                <CheckCircle2 className="w-3.5 h-3.5 text-lime-400" />
                <span>100% Consented Exchange</span>
              </div>
              <div className="flex items-center gap-1.5 bg-slate-900 px-3 py-1.5 rounded-full border border-slate-800">
                <ShieldCheck className="w-3.5 h-3.5 text-emerald-400" />
                <span>OTP Verified Security</span>
              </div>
            </div>
          </div>

          {/* Column 2: Platform Navigation (3 cols) */}
          <div className="lg:col-span-3 space-y-4">
            <h4 className="font-black text-xs text-lime-400 uppercase tracking-widest border-l-2 border-lime-400 pl-2">
              Platform Features
            </h4>
            <ul className="space-y-2.5 text-xs font-semibold text-slate-400">
              <li>
                <Link href="#how-it-works" className="hover:text-lime-400 transition-colors flex items-center gap-2">
                  <ArrowRight className="w-3 h-3 text-slate-600" />
                  <span>Mutual Consent Connections</span>
                </Link>
              </li>
              <li>
                <Link href="#simulator" className="hover:text-lime-400 transition-colors flex items-center gap-2">
                  <ArrowRight className="w-3 h-3 text-slate-600" />
                  <span>Earnings &amp; Reach Calculator</span>
                </Link>
              </li>
              <li>
                <Link href="#reels-feed" className="hover:text-lime-400 transition-colors flex items-center gap-2">
                  <ArrowRight className="w-3 h-3 text-slate-600" />
                  <span>24-Hour Status Video Ads Feed</span>
                </Link>
              </li>
              <li>
                <Link href="#security" className="hover:text-lime-400 transition-colors flex items-center gap-2">
                  <ArrowRight className="w-3 h-3 text-slate-600" />
                  <span>Phone Security &amp; OTP Gateway</span>
                </Link>
              </li>
            </ul>
          </div>

          {/* Column 3: Explicit Legal & Governance (3 cols) */}
          <div className="lg:col-span-3 space-y-4">
            <h4 className="font-black text-xs text-lime-400 uppercase tracking-widest border-l-2 border-lime-400 pl-2">
              Legal &amp; Governance
            </h4>
            <ul className="space-y-3 text-xs font-bold">
              <li>
                <Link 
                  href="/privacy" 
                  className="p-2.5 rounded-[12px] bg-slate-900 border border-slate-800 hover:border-lime-400/50 hover:bg-slate-900/90 text-slate-200 hover:text-lime-400 transition-all flex items-center justify-between group"
                >
                  <div className="flex items-center gap-2.5">
                    <Lock className="w-4 h-4 text-lime-400" />
                    <span>Privacy Policy</span>
                  </div>
                  <ArrowRight className="w-3.5 h-3.5 text-slate-500 group-hover:text-lime-400 group-hover:translate-x-0.5 transition-transform" />
                </Link>
              </li>

              <li>
                <Link 
                  href="/terms" 
                  className="p-2.5 rounded-[12px] bg-slate-900 border border-slate-800 hover:border-lime-400/50 hover:bg-slate-900/90 text-slate-200 hover:text-lime-400 transition-all flex items-center justify-between group"
                >
                  <div className="flex items-center gap-2.5">
                    <Scale className="w-4 h-4 text-lime-400" />
                    <span>Terms &amp; Conditions</span>
                  </div>
                  <ArrowRight className="w-3.5 h-3.5 text-slate-500 group-hover:text-lime-400 group-hover:translate-x-0.5 transition-transform" />
                </Link>
              </li>

              <li>
                <Link 
                  href="/terms" 
                  className="p-2.5 rounded-[12px] bg-slate-900 border border-slate-800 hover:border-lime-400/50 hover:bg-slate-900/90 text-slate-200 hover:text-lime-400 transition-all flex items-center justify-between group"
                >
                  <div className="flex items-center gap-2.5">
                    <FileText className="w-4 h-4 text-lime-400" />
                    <span>Anti-Spam &amp; Retention Rules</span>
                  </div>
                  <ArrowRight className="w-3.5 h-3.5 text-slate-500 group-hover:text-lime-400 group-hover:translate-x-0.5 transition-transform" />
                </Link>
              </li>
            </ul>
          </div>

          {/* Column 4: Mobile App Store Hub (2 cols) */}
          <div className="lg:col-span-2 space-y-4">
            <h4 className="font-black text-xs text-lime-400 uppercase tracking-widest border-l-2 border-lime-400 pl-2">
              Mobile App
            </h4>
            
            <p className="text-slate-400 text-xs font-semibold leading-relaxed">
              Download official NELO app for Android &amp; iOS devices.
            </p>

            <div className="flex flex-col gap-2.5">
              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="w-full bg-slate-900 hover:bg-slate-800 border border-slate-700 text-white rounded-[12px] px-4 py-2.5 flex items-center justify-between text-xs font-bold transition shadow-sm"
              >
                <div className="flex items-center gap-2.5">
                  <svg className="w-5 h-5" viewBox="0 0 24 24" fill="none">
                    <path d="M3.609 1.814L13.792 12 3.61 22.186a1.44 1.44 0 01-.61-.986V2.8a1.44 1.44 0 01.609-.986z" fill="#00D2FF"/>
                    <path d="M17.156 8.636l-3.364 3.364 3.364 3.364 3.82-2.17a1.42 1.42 0 000-2.388l-3.82-2.17z" fill="#FFD000"/>
                    <path d="M3.609 1.814L13.792 12l3.364-3.364L5.344.409a1.42 1.42 0 00-1.735 1.405z" fill="#00F076"/>
                    <path d="M13.792 12L3.609 22.186A1.42 1.42 0 005.344 23.591l11.812-6.591-3.364-3.364z" fill="#FF3A44"/>
                  </svg>
                  <div className="text-left leading-none">
                    <p className="text-[9px] text-slate-400 uppercase font-semibold">GET IT ON</p>
                    <p className="text-xs font-black text-white mt-0.5">Google Play</p>
                  </div>
                </div>
                <span className="text-[10px] text-lime-400 font-extrabold bg-lime-400/10 px-2 py-0.5 rounded-full border border-lime-400/20">Android</span>
              </button>

              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="w-full bg-slate-900 hover:bg-slate-800 border border-slate-700 text-white rounded-[12px] px-4 py-2.5 flex items-center justify-between text-xs font-bold transition shadow-sm"
              >
                <div className="flex items-center gap-2.5">
                  <svg className="w-5 h-5 fill-current text-white" viewBox="0 0 24 24">
                    <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 4.02c.64-.78 1.08-1.85.96-2.92-.93.04-2.06.62-2.73 1.4-.6.69-1.12 1.79-.98 2.85 1.04.08 2.11-.55 2.75-1.33z"/>
                  </svg>
                  <div className="text-left leading-none">
                    <p className="text-[9px] text-slate-400 uppercase font-semibold">DOWNLOAD ON THE</p>
                    <p className="text-xs font-black text-white mt-0.5">App Store</p>
                  </div>
                </div>
                <span className="text-[10px] text-lime-400 font-extrabold bg-lime-400/10 px-2 py-0.5 rounded-full border border-lime-400/20">iOS</span>
              </button>
            </div>
          </div>

        </div>

        {/* Bottom Copyright & Compliance Bar */}
        <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs font-semibold text-slate-500">
          <p>© {new Date().getFullYear()} NELO Marketplace. All rights reserved.</p>
          <div className="flex items-center gap-2 text-[11px] text-slate-400">
            <ShieldCheck className="w-3.5 h-3.5 text-lime-400" />
            <span>Governed strictly by Section 4.10 Retention Rules R1–R9.</span>
          </div>
        </div>

      </div>
    </footer>
  );
}
