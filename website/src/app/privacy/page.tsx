import React from 'react';
import Link from 'next/link';
import Navbar from '@/components/Navbar';
import Footer from '@/components/Footer';
import { ShieldCheck, Lock, EyeOff, UserCheck, ArrowLeft, RefreshCw } from 'lucide-react';

export const metadata = {
  title: 'Privacy Policy — NELO Marketplace',
  description: 'Official Privacy Policy detailing permission-based data consent, 2-way contact exchange, mobile OTP phone verification, and strict anti-spam protection.',
};

/**
 * Privacy Policy Page.
 * Governed 100% by reference/relationship_rules.md data consent standards.
 */
export default function PrivacyPage(): React.JSX.Element {
  return (
    <div className="min-h-screen bg-white text-slate-950 flex flex-col font-sans">
      <Navbar />

      <main className="flex-1 max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-16 sm:py-24">
        
        {/* Navigation Breadcrumb */}
        <div className="mb-8">
          <Link
            href="/"
            className="inline-flex items-center gap-2 text-xs font-bold text-slate-500 hover:text-slate-900 transition-colors"
          >
            <ArrowLeft className="w-4 h-4" />
            <span>Back to Home</span>
          </Link>
        </div>

        {/* Header Title */}
        <div className="space-y-4 pb-10 border-b border-slate-200">
          <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-emerald-100 text-emerald-800 text-xs font-bold uppercase tracking-wider">
            <ShieldCheck className="w-4 h-4" />
            <span>Permission-Based Data Policy</span>
          </div>

          <h1 className="text-3xl sm:text-5xl font-black tracking-tight text-slate-950">
            Privacy Policy &amp; Data Consent
          </h1>

          <p className="text-slate-600 text-sm sm:text-base leading-relaxed max-w-2xl">
            How NELO protects your mobile data, enforces 100% mutual consent, and safeguards your contact details from unauthorized access.
          </p>

          <div className="pt-2 text-xs text-slate-400 font-semibold">
            Effective Date: Version 1.1 • Strict Consented Mutual Exchange Standards
          </div>
        </div>

        {/* Content Body */}
        <div className="py-10 space-y-12 text-slate-800 leading-relaxed text-sm sm:text-base">
          
          {/* Core Principle */}
          <section className="space-y-4">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <Lock className="w-6 h-6 text-emerald-700" />
              <span>1. Zero Contact Selling Guarantee</span>
            </h2>
            <div className="p-5 rounded-[15px] bg-slate-50 border border-slate-200 space-y-3">
              <p className="font-bold text-slate-900">
                You never sell your phone number or contacts on NELO. You grant a revocable, 2-way permission.
              </p>
              <p className="text-xs text-slate-600">
                NELO operates on a strict permission-based relationship model. Contacts are never auctioned, harvested, or transferred to third-party data brokers. Businesses only receive contact access when you explicitly grant consent through mutual category selection.
              </p>
            </div>
          </section>

          {/* Data Collected */}
          <section className="space-y-4">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <UserCheck className="w-6 h-6 text-emerald-700" />
              <span>2. Verified Data Collection &amp; Phone Authentication</span>
            </h2>
            <p>
              To ensure 100% genuine relationships and eliminate fake accounts, bots, and contact farming, NELO collects and authenticates:
            </p>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-2">
              <div className="p-4 rounded-[15px] border border-slate-200 bg-white space-y-1 shadow-sm">
                <span className="text-xs font-bold text-slate-400 uppercase">Mobile Phone Verification</span>
                <p className="font-extrabold text-slate-900 text-sm">Authenticated via Real-Time SMS OTP</p>
                <p className="text-xs text-slate-500">Confirms genuine active mobile ownership.</p>
              </div>

              <div className="p-4 rounded-[15px] border border-slate-200 bg-white space-y-1 shadow-sm">
                <span className="text-xs font-bold text-slate-400 uppercase">Category Interests</span>
                <p className="font-extrabold text-slate-900 text-sm">Explicitly Chosen Preferences</p>
                <p className="text-xs text-slate-500">Only receive requests from categories you selected.</p>
              </div>
            </div>
          </section>

          {/* 2-Way Consented Exchange */}
          <section className="space-y-4">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <RefreshCw className="w-6 h-6 text-emerald-700" />
              <span>3. Fair 2-Way Consented Exchange</span>
            </h2>
            <p className="text-xs sm:text-sm text-slate-700">
              When a mutual connection is established, both customer and business save each other’s verified mobile contact. Data visibility is strictly 2-way and equal.
            </p>
          </section>

          {/* Right of Revocation */}
          <section className="space-y-4">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <EyeOff className="w-6 h-6 text-emerald-700" />
              <span>4. Right of Revocation (Instant Unsync)</span>
            </h2>
            <div className="p-5 rounded-[15px] bg-emerald-50 border border-emerald-200 text-emerald-950 space-y-2">
              <h4 className="font-bold text-sm">100% User Control</h4>
              <p className="text-xs leading-relaxed">
                You maintain complete control to break any connection (unsync) at any time directly within the application. Breaking a connection within the 5-day clearance window forfeits any uncredited pending reward, but instantly revokes relationship permission.
              </p>
            </div>
          </section>

        </div>

      </main>

      <Footer />
    </div>
  );
}
