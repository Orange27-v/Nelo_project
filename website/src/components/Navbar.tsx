'use client';

import React, { useState, useEffect } from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { ArrowRight, Building2, UserCheck, Menu, X } from 'lucide-react';

interface NavbarProps {
  activeMode: 'customer' | 'business';
  setActiveMode: (mode: 'customer' | 'business') => void;
  onOpenDownloadModal: () => void;
}

/**
 * Navbar Component for NELO Website.
 * Features a glassmorphism floating bar on scroll, dynamic role switching, and responsive mobile menu.
 */
export default function Navbar({ activeMode, setActiveMode, onOpenDownloadModal }: NavbarProps): React.JSX.Element {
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
    <header className={`fixed top-0 left-0 right-0 z-50 transition-all duration-300 ${
      isScrolled ? 'py-3 bg-white/90 backdrop-blur-md shadow-md border-b border-gray-100' : 'py-5 bg-transparent'
    }`}>
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between">
          
          {/* Brand Logo & Title */}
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
              <span className="font-extrabold text-2xl tracking-tight text-slate-900 leading-none">
                NELO
              </span>
              <span className="text-[10px] font-bold text-emerald-600 tracking-wider uppercase mt-0.5">
                Marketplace
              </span>
            </div>
          </Link>

          {/* Desktop Navigation Links */}
          <nav className="hidden md:flex items-center gap-8 font-semibold text-sm text-slate-700">
            <Link href="#how-it-works" className="hover:text-emerald-600 transition-colors">
              How It Works
            </Link>
            <Link href="#simulator" className="hover:text-emerald-600 transition-colors">
              Earnings Simulator
            </Link>
            <Link href="#reels-feed" className="hover:text-emerald-600 transition-colors flex items-center gap-1.5">
              <span>Reels &amp; Ads</span>
              <span className="px-2 py-0.5 text-[10px] font-bold bg-lime-400 text-slate-900 rounded-full uppercase">
                Status Ads
              </span>
            </Link>
            <Link href="#security" className="hover:text-emerald-600 transition-colors">
              Verification &amp; Safety
            </Link>
          </nav>

          {/* Mode Switcher Pill & CTA */}
          <div className="hidden lg:flex items-center gap-4">
            
            {/* Customer vs Business View Selector */}
            <div className="flex items-center bg-slate-900/90 p-1 rounded-full border border-slate-700 shadow-inner">
              <button
                type="button"
                onClick={() => setActiveMode('customer')}
                className={`flex items-center gap-1.5 px-3.5 py-1.5 rounded-full text-xs font-bold transition-all ${
                  activeMode === 'customer'
                    ? 'bg-lime-400 text-slate-950 shadow'
                    : 'text-slate-300 hover:text-white'
                }`}
              >
                <UserCheck className="w-3.5 h-3.5" />
                <span>Earn ₦25</span>
              </button>
              <button
                type="button"
                onClick={() => setActiveMode('business')}
                className={`flex items-center gap-1.5 px-3.5 py-1.5 rounded-full text-xs font-bold transition-all ${
                  activeMode === 'business'
                    ? 'bg-lime-400 text-slate-950 shadow'
                    : 'text-slate-300 hover:text-white'
                }`}
              >
                <Building2 className="w-3.5 h-3.5" />
                <span>For Business</span>
              </button>
            </div>

            {/* Download App Button */}
            <button
              type="button"
              onClick={onOpenDownloadModal}
              className="pill-btn-dark"
            >
              <span>Download App</span>
              <ArrowRight className="w-4 h-4 text-lime-400" />
            </button>
          </div>

          {/* Mobile Menu Toggle Button */}
          <button
            type="button"
            onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
            className="md:hidden p-2 text-slate-900 hover:bg-slate-100 rounded-lg transition-colors"
            aria-label="Toggle menu"
          >
            {mobileMenuOpen ? <X className="w-6 h-6" /> : <Menu className="w-6 h-6" />}
          </button>
        </div>
      </div>

      {/* Mobile Drawer Menu */}
      {mobileMenuOpen && (
        <div className="md:hidden bg-white border-b border-gray-200 px-4 pt-4 pb-6 space-y-4 shadow-xl">
          <nav className="flex flex-col space-y-3 font-semibold text-slate-800">
            <Link 
              href="#how-it-works" 
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2 rounded-lg hover:bg-slate-50"
            >
              How It Works
            </Link>
            <Link 
              href="#simulator" 
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2 rounded-lg hover:bg-slate-50"
            >
              Earnings Simulator
            </Link>
            <Link 
              href="#reels-feed" 
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2 rounded-lg hover:bg-slate-50"
            >
              Reels &amp; Ads Timeline
            </Link>
            <Link 
              href="#security" 
              onClick={() => setMobileMenuOpen(false)}
              className="px-3 py-2 rounded-lg hover:bg-slate-50"
            >
              Verification &amp; Safety
            </Link>
          </nav>

          <div className="pt-2 border-t border-slate-100 space-y-3">
            <div className="flex items-center justify-between bg-slate-900 p-1.5 rounded-full">
              <button
                type="button"
                onClick={() => { setActiveMode('customer'); setMobileMenuOpen(false); }}
                className={`flex-1 text-center py-2 rounded-full text-xs font-bold ${
                  activeMode === 'customer' ? 'bg-lime-400 text-slate-950' : 'text-slate-300'
                }`}
              >
                Customer Mode (Earn)
              </button>
              <button
                type="button"
                onClick={() => { setActiveMode('business'); setMobileMenuOpen(false); }}
                className={`flex-1 text-center py-2 rounded-full text-xs font-bold ${
                  activeMode === 'business' ? 'bg-lime-400 text-slate-950' : 'text-slate-300'
                }`}
              >
                Business Mode (Grow)
              </button>
            </div>

            <button
              type="button"
              onClick={() => { setMobileMenuOpen(false); onOpenDownloadModal(); }}
              className="w-full pill-btn-dark justify-center"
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
