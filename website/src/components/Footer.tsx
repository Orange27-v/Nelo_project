'use client';

import React from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight, ShieldCheck } from 'lucide-react';

interface FooterProps {
  onOpenDownloadModal: () => void;
}

/**
 * Footer Component.
 * Dark obsidian background with navigation, safety information, and brand tagline.
 */
export default function Footer({ onOpenDownloadModal }: FooterProps): React.JSX.Element {
  return (
    <footer className="bg-slate-950 text-white border-t border-slate-800 pt-16 pb-12">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        
        <div className="grid grid-cols-1 md:grid-cols-12 gap-12 pb-12 border-b border-slate-800">
          
          {/* Brand & Description (5 cols) */}
          <div className="md:col-span-5 space-y-4">
            <Link href="/" className="flex items-center gap-3 text-decoration-none">
              <div className="relative w-9 h-9">
                <Image 
                  src="/logo.svg" 
                  alt="NELO Logo" 
                  fill 
                  className="object-contain"
                />
              </div>
              <span className="font-extrabold text-2xl tracking-tight text-white">
                NELO
              </span>
            </Link>

            <p className="text-slate-400 text-sm leading-relaxed max-w-sm">
              The permission-based customer relationship platform. Connect, exchange verified contacts fairly, earn rewards for retained connections, and grow your local business ecosystem.
            </p>

            <div className="pt-2">
              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="pill-btn-lime text-xs px-6 py-3"
              >
                <span>Download App Now</span>
                <ArrowRight className="w-4 h-4 text-slate-950" />
              </button>
            </div>
          </div>

          {/* Quick Links (3 cols) */}
          <div className="md:col-span-3 space-y-3">
            <h4 className="font-extrabold text-sm text-white uppercase tracking-wider">
              Platform Navigation
            </h4>
            <ul className="space-y-2 text-xs font-semibold text-slate-400">
              <li>
                <Link href="#how-it-works" className="hover:text-lime-400 transition-colors">
                  Mutual Connections
                </Link>
              </li>
              <li>
                <Link href="#simulator" className="hover:text-lime-400 transition-colors">
                  Rewards &amp; Reach Calculator
                </Link>
              </li>
              <li>
                <Link href="#reels-feed" className="hover:text-lime-400 transition-colors">
                  Short Video Status Ads
                </Link>
              </li>
              <li>
                <Link href="#security" className="hover:text-lime-400 transition-colors">
                  Phone Security &amp; Privacy
                </Link>
              </li>
            </ul>
          </div>

          {/* Legal & Safety (4 cols) */}
          <div className="md:col-span-4 space-y-3">
            <h4 className="font-extrabold text-sm text-white uppercase tracking-wider">
              Safety &amp; Compliance
            </h4>
            <ul className="space-y-2 text-xs font-semibold text-slate-400">
              <li className="flex items-center gap-2">
                <ShieldCheck className="w-3.5 h-3.5 text-lime-400" />
                <span>Verified Mobile Phone Gateway</span>
              </li>
              <li>
                <span className="hover:text-lime-400 cursor-pointer">
                  Mutual Consent &amp; Privacy Policy
                </span>
              </li>
              <li>
                <span className="hover:text-lime-400 cursor-pointer">
                  Terms of Service &amp; Fair Exchange Rules
                </span>
              </li>
              <li>
                <span className="hover:text-lime-400 cursor-pointer">
                  Anti-Spam &amp; Retention Policy
                </span>
              </li>
            </ul>
          </div>

        </div>

        {/* Bottom Bar */}
        <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs font-semibold text-slate-500">
          <p>© {new Date().getFullYear()} NELO Marketplace. All rights reserved.</p>
          <div className="flex items-center gap-1">
            <span>Designed for Mr Prime &amp; Salton Business Solutions</span>
          </div>
        </div>

      </div>
    </footer>
  );
}
