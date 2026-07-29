'use client';

import React, { useState, useEffect } from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight, Menu, X } from 'lucide-react';

interface NavbarProps {
  activeMode?: 'customer' | 'business';
  setActiveMode?: (mode: 'customer' | 'business') => void;
  onOpenDownloadModal?: () => void;
}

/**
 * Floating 15px Rounded Navbar Component.
 * Features a sleek rounded container (15px border radius), navigation links, and action button.
 */
export default function Navbar({
  onOpenDownloadModal = () => {},
}: NavbarProps): React.JSX.Element {
  const [isScrolled, setIsScrolled] = useState<boolean>(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState<boolean>(false);

  useEffect(() => {
    const handleScroll = (): void => {
      if (window.scrollY > 20) {
        setIsScrolled(true);
      } else {
        setIsScrolled(false);
      }
    };
    window.addEventListener('scroll', handleScroll);
    return () => window.removeEventListener('scroll', handleScroll);
  }, []);

  return (
    <header className="fixed top-3 sm:top-5 left-1/2 -translate-x-1/2 z-50 w-full max-w-[1480px] px-4 sm:px-8 lg:px-12 transition-all duration-300">
      
      {/* Floating 15px Rounded Shell */}
      <div className={`rounded-[15px] transition-all duration-300 border px-4 sm:px-6 py-2.5 sm:py-3 flex items-center justify-between ${
        isScrolled
          ? 'bg-white/95 backdrop-blur-xl border-slate-200/90 shadow-sm'
          : 'bg-white/85 backdrop-blur-md border-slate-950/10 shadow-sm'
      }`}>
        
        {/* Brand Logo & Title */}
        <Link href="/" className="flex items-center gap-2.5 text-decoration-none group">
          <div className="relative w-8 h-8 sm:w-9 sm:h-9 transition-transform duration-300 group-hover:scale-105">
            <Image 
              src="/logo.svg" 
              alt="NELO Logo" 
              fill 
              className="object-contain"
              priority
            />
          </div>
          <div className="flex flex-col">
            <span className="font-extrabold text-xl sm:text-2xl tracking-tight text-slate-950 leading-none">
              NELO
            </span>
            <span className="text-[9px] sm:text-[10px] font-bold text-emerald-700 tracking-wider uppercase mt-0.5">
              Marketplace
            </span>
          </div>
        </Link>

        {/* Desktop Navigation Links */}
        <nav className="hidden md:flex items-center gap-8 font-semibold text-xs sm:text-sm text-slate-700">
          <Link href="#how-it-works" className="hover:text-emerald-700 transition-colors">
            How It Works
          </Link>
          <Link href="#simulator" className="hover:text-emerald-700 transition-colors">
            Calculator
          </Link>
          <Link href="#reels-feed" className="hover:text-emerald-700 transition-colors flex items-center gap-1.5">
            <span>Status Ads</span>
            <span className="px-2 py-0.5 text-[9px] font-bold bg-lime-400 text-slate-950 rounded-full uppercase">
              Video
            </span>
          </Link>
          <Link href="#security" className="hover:text-emerald-700 transition-colors">
            Security
          </Link>
          <Link
            href="/download"
            className="flex items-center gap-1.5 text-emerald-700 font-bold hover:text-emerald-800 transition-colors"
          >
            <span>Get the App</span>
            <ArrowRight className="w-3 h-3" />
          </Link>
        </nav>

        {/* Download App Action Button */}
        <div className="hidden lg:flex items-center gap-3">
          <button
            type="button"
            onClick={onOpenDownloadModal}
            className="pill-btn-dark text-xs px-5 py-2.5"
          >
            <span>Download App</span>
            <ArrowRight className="w-3.5 h-3.5 text-lime-400" />
          </button>
        </div>

        {/* Mobile Menu Toggle Button */}
        <button
          type="button"
          onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
          className="md:hidden p-1.5 text-slate-950 hover:bg-slate-100 rounded-[10px] transition-colors"
          aria-label="Toggle menu"
        >
          {mobileMenuOpen ? <X className="w-5 h-5" /> : <Menu className="w-5 h-5" />}
        </button>

      </div>

      {/* Mobile Drawer Menu */}
      {mobileMenuOpen && (
        <div className="md:hidden mt-2 bg-white/95 backdrop-blur-xl border border-slate-200 shadow-md rounded-[15px] p-5 space-y-4 animate-fadeIn">
          <nav className="flex flex-col space-y-1 font-semibold text-xs text-slate-800">
            <Link
              href="#how-it-works"
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2.5 rounded-xl hover:bg-slate-100 transition-colors"
            >
              How It Works
            </Link>
            <Link
              href="#simulator"
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2.5 rounded-xl hover:bg-slate-100 transition-colors"
            >
              Earnings Calculator
            </Link>
            <Link
              href="#reels-feed"
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2.5 rounded-xl hover:bg-slate-100 transition-colors"
            >
              Status Video Ads
            </Link>
            <Link
              href="#security"
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2.5 rounded-xl hover:bg-slate-100 transition-colors"
            >
              Security
            </Link>
            <Link
              href="/download"
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2.5 rounded-xl bg-emerald-50 text-emerald-700 font-bold flex items-center justify-between hover:bg-emerald-100 transition-colors"
            >
              <span>Get the App</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </Link>
          </nav>

          <div className="pt-2 border-t border-slate-100">
            <button
              type="button"
              onClick={() => { setMobileMenuOpen(false); onOpenDownloadModal(); }}
              className="w-full pill-btn-dark justify-center text-xs py-3"
            >
              <span>Download NELO App</span>
              <ArrowRight className="w-4 h-4 text-lime-400" />
            </button>
          </div>
        </div>
      )}

    </header>
  );
}
