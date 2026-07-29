'use client';

import React from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight, ShieldCheck } from 'lucide-react';

interface FooterProps {
  onOpenDownloadModal?: () => void;
}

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

const NAV_LINKS = [
  { label: 'How It Works', href: '#how-it-works' },
  { label: 'Calculator', href: '#simulator' },
  { label: 'Status Ads', href: '#reels-feed' },
  { label: 'Security', href: '#security' },
];

const LEGAL_LINKS = [
  { label: 'Privacy Policy', href: '/privacy' },
  { label: 'Terms & Conditions', href: '/terms' },
];

/**
 * Footer — Clean, elegant, minimal dark footer.
 * Three logical rows: brand + nav | app store CTAs | copyright bar.
 */
export default function Footer({ onOpenDownloadModal = () => {} }: FooterProps): React.JSX.Element {
  return (
    <footer
      className="relative overflow-hidden"
      style={{ backgroundColor: '#070C14', borderTop: '1px solid rgba(255,255,255,0.06)' }}
    >
      {/* Subtle background glow */}
      <div
        className="absolute bottom-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] rounded-full blur-3xl opacity-10 pointer-events-none"
        style={{ backgroundColor: '#86F554' }}
      />

      <div className="relative z-10 max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12">

        {/* ── Top section ── */}
        <div className="py-14 sm:py-16 flex flex-col lg:flex-row lg:items-start gap-12 lg:gap-0 lg:justify-between">

          {/* Brand */}
          <div className="space-y-5 lg:max-w-xs">
            <Link href="/" className="inline-flex items-center gap-3 group">
              <div className="relative w-9 h-9 transition-transform duration-300 group-hover:scale-105">
                <Image src="/logo.svg" alt="NELO" fill className="object-contain" priority />
              </div>
              <div className="flex flex-col leading-none">
                <span className="font-black text-2xl tracking-tight text-white">NELO</span>
                <span className="text-[10px] font-bold uppercase tracking-widest mt-0.5" style={{ color: '#86F554' }}>
                  Marketplace
                </span>
              </div>
            </Link>

            <p className="text-sm leading-relaxed" style={{ color: '#64748B' }}>
              The permission-based customer relationship platform. Earn ₦25 per verified connection. Built for Nigeria.
            </p>

            <div className="flex items-center gap-2 text-xs font-semibold" style={{ color: '#94A3B8' }}>
              <ShieldCheck className="w-3.5 h-3.5 shrink-0" style={{ color: '#86F554' }} />
              <span>100% Consented · OTP Verified · Zero Spam</span>
            </div>
          </div>

          {/* Nav + Legal side by side */}
          <div className="flex flex-col sm:flex-row gap-10 sm:gap-16">

            {/* Platform nav */}
            <div className="space-y-4">
              <p
                className="text-[10px] font-bold uppercase tracking-widest"
                style={{ color: '#475569' }}
              >
                Platform
              </p>
              <ul className="space-y-3">
                {NAV_LINKS.map((link) => (
                  <li key={link.label}>
                    <Link
                      href={link.href}
                      className="text-sm font-medium transition-colors duration-150 hover:text-white"
                      style={{ color: '#64748B' }}
                    >
                      {link.label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>

            {/* Legal nav */}
            <div className="space-y-4">
              <p
                className="text-[10px] font-bold uppercase tracking-widest"
                style={{ color: '#475569' }}
              >
                Legal
              </p>
              <ul className="space-y-3">
                {LEGAL_LINKS.map((link) => (
                  <li key={link.label}>
                    <Link
                      href={link.href}
                      className="text-sm font-medium transition-colors duration-150 hover:text-white"
                      style={{ color: '#64748B' }}
                    >
                      {link.label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>

          </div>

          {/* App CTAs */}
          <div className="space-y-4 lg:text-right">
            <p
              className="text-[10px] font-bold uppercase tracking-widest"
              style={{ color: '#475569' }}
            >
              Get the App
            </p>

            <div className="flex flex-col gap-2.5">
              {/* Google Play */}
              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="group flex items-center gap-3 px-4 py-3 rounded-[14px] border transition-all duration-200 hover:border-white/20"
                style={{ backgroundColor: 'rgba(255,255,255,0.04)', borderColor: 'rgba(255,255,255,0.08)' }}
              >
                <PlayStoreIcon className="w-6 h-6 shrink-0" />
                <div className="text-left">
                  <p className="text-[9px] font-semibold uppercase tracking-wide" style={{ color: '#64748B' }}>
                    Get it on
                  </p>
                  <p className="text-sm font-black text-white leading-tight">Google Play</p>
                </div>
                <ArrowRight
                  className="w-3.5 h-3.5 ml-auto opacity-0 group-hover:opacity-100 transition-opacity"
                  style={{ color: '#86F554' }}
                />
              </button>

              {/* App Store */}
              <button
                type="button"
                onClick={onOpenDownloadModal}
                className="group flex items-center gap-3 px-4 py-3 rounded-[14px] border transition-all duration-200 hover:border-white/20"
                style={{ backgroundColor: 'rgba(255,255,255,0.04)', borderColor: 'rgba(255,255,255,0.08)' }}
              >
                <AppStoreIcon className="w-6 h-6 shrink-0 text-white" />
                <div className="text-left">
                  <p className="text-[9px] font-semibold uppercase tracking-wide" style={{ color: '#64748B' }}>
                    Download on the
                  </p>
                  <p className="text-sm font-black text-white leading-tight">App Store</p>
                </div>
                <ArrowRight
                  className="w-3.5 h-3.5 ml-auto opacity-0 group-hover:opacity-100 transition-opacity"
                  style={{ color: '#86F554' }}
                />
              </button>

              {/* Dedicated download page link */}
              <Link
                href="/download"
                className="text-center text-xs font-bold py-2 transition-colors duration-150 hover:text-white"
                style={{ color: '#86F554' }}
              >
                View full download page →
              </Link>
            </div>
          </div>

        </div>

        {/* ── Bottom bar ── */}
        <div
          className="py-6 flex flex-col sm:flex-row items-center justify-between gap-3 text-xs font-medium"
          style={{ borderTop: '1px solid rgba(255,255,255,0.06)', color: '#334155' }}
        >
          <p>© {new Date().getFullYear()} NELO Technologies Ltd. All rights reserved.</p>

          <div className="flex items-center gap-5">
            <Link href="/privacy" className="hover:text-white transition-colors">Privacy</Link>
            <Link href="/terms" className="hover:text-white transition-colors">Terms</Link>
            <Link href="/download" className="hover:text-white transition-colors">Download</Link>
          </div>
        </div>

      </div>
    </footer>
  );
}
