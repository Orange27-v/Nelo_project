'use client';

import React from 'react';
import { ShieldCheck, Lock, Smartphone, RefreshCw, UserCheck } from 'lucide-react';

/**
 * SecurityTrust Component.
 * Highlights phone verification security, retention rules, and 100% mutual consent.
 */
export default function SecurityTrust(): React.JSX.Element {
  return (
    <section id="security" className="py-20 bg-slate-50 border-y border-slate-200">
      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12">
        
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 items-center">
          
          <div className="lg:col-span-5 space-y-6">
            <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-emerald-100 text-emerald-800 text-xs font-bold uppercase tracking-wider">
              <ShieldCheck className="w-4 h-4" />
              <span>Trust &amp; Permission Security</span>
            </div>

            <h2 className="text-2xl sm:text-3xl lg:text-4xl font-extrabold text-slate-950 tracking-tight">
              Built on 100% Verified <br />
              <span className="text-emerald-700">Phone Security &amp; Consent</span>
            </h2>

            <p className="text-slate-600 text-xs sm:text-sm lg:text-base leading-relaxed">
              We eliminate fake profiles, bots, and unverified contacts. Every member on NELO is authenticated via strict mobile phone verification before joining the marketplace.
            </p>

            <div className="space-y-4 pt-2">
              <div className="flex items-start gap-3">
                <div className="w-8 h-8 rounded-full bg-emerald-100 text-emerald-800 flex items-center justify-center font-bold text-xs flex-shrink-0 mt-0.5">
                  1
                </div>
                <div>
                  <h4 className="font-bold text-slate-900 text-sm">Mutual Consent Guarantee</h4>
                  <p className="text-xs text-slate-500">Users only receive connection requests from categories they explicitly selected during registration.</p>
                </div>
              </div>

              <div className="flex items-start gap-3">
                <div className="w-8 h-8 rounded-full bg-emerald-100 text-emerald-800 flex items-center justify-center font-bold text-xs flex-shrink-0 mt-0.5">
                  2
                </div>
                <div>
                  <h4 className="font-bold text-slate-900 text-sm">Fair 2-Way Exchange</h4>
                  <p className="text-xs text-slate-500">Both customer and business save each other’s contact details, ensuring 2-way consented visibility.</p>
                </div>
              </div>

              <div className="flex items-start gap-3">
                <div className="w-8 h-8 rounded-full bg-emerald-100 text-emerald-800 flex items-center justify-center font-bold text-xs flex-shrink-0 mt-0.5">
                  3
                </div>
                <div>
                  <h4 className="font-bold text-slate-900 text-sm">Retention &amp; Anti-Spam</h4>
                  <p className="text-xs text-slate-500">Rewards clear when connections hold. Misuse or spam behavior triggers immediate platform bans.</p>
                </div>
              </div>
            </div>

          </div>

          {/* Right Column Graphic */}
          <div className="lg:col-span-7">
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-6">
              
              <div className="bg-white p-6 rounded-[15px] border border-slate-200 shadow-md space-y-3">
                <Smartphone className="w-8 h-8 text-emerald-600" />
                <h4 className="font-bold text-slate-900 text-base">Mobile Phone Verification</h4>
                <p className="text-xs text-slate-500 leading-relaxed">
                  Real-time mobile OTP verification ensures every connected contact is a genuine, active line.
                </p>
              </div>

              <div className="bg-white p-6 rounded-[15px] border border-slate-200 shadow-md space-y-3">
                <RefreshCw className="w-8 h-8 text-emerald-600" />
                <h4 className="font-bold text-slate-900 text-base">Automated Wallet Rewards</h4>
                <p className="text-xs text-slate-500 leading-relaxed">
                  ₦25 clears to user wallets upon verified relationship retention without manual delays.
                </p>
              </div>

              <div className="bg-white p-6 rounded-[15px] border border-slate-200 shadow-md space-y-3">
                <Lock className="w-8 h-8 text-emerald-600" />
                <h4 className="font-bold text-slate-900 text-base">Data Privacy</h4>
                <p className="text-xs text-slate-500 leading-relaxed">
                  Your contact details are shared strictly with approved mutual matches and never sold to third parties.
                </p>
              </div>

              <div className="bg-white p-6 rounded-[15px] border border-slate-200 shadow-md space-y-3">
                <UserCheck className="w-8 h-8 text-emerald-600" />
                <h4 className="font-bold text-slate-900 text-base">Verification Badges</h4>
                <p className="text-xs text-slate-500 leading-relaxed">
                  Gold, Pro, and Enterprise badges signal authentic registered businesses to eliminate scams.
                </p>
              </div>

            </div>
          </div>

        </div>

      </div>
    </section>
  );
}
