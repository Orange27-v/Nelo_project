import React from 'react';
import Link from 'next/link';
import Navbar from '@/components/Navbar';
import Footer from '@/components/Footer';
import { ShieldCheck, Scale, AlertTriangle, CheckCircle2, Lock, ArrowLeft } from 'lucide-react';

export const metadata = {
  title: 'Terms & Conditions — NELO Marketplace',
  description: 'Official Terms & Conditions governing permission-based connections, the 5-day clearance window, retention rules R1–R9, and reward eligibility.',
};

/**
 * Terms and Conditions Page.
 * Governed 100% by reference/relationship_rules.md.
 */
export default function TermsPage(): React.JSX.Element {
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
            <Scale className="w-4 h-4" />
            <span>Legal Handbook &amp; Governance (v1.1)</span>
          </div>

          <h1 className="text-3xl sm:text-5xl font-black tracking-tight text-slate-950">
            Terms &amp; Conditions of Service
          </h1>

          <p className="text-slate-600 text-sm sm:text-base leading-relaxed max-w-2xl">
            These terms govern how connections are formed, held, broken, and paid for on NELO Marketplace. By using NELO, you agree to these binding rules.
          </p>

          <div className="pt-2 text-xs text-slate-400 font-semibold">
            Last Updated: Version 1.1 • Governed by Relationship Governance Rules R1–R9
          </div>
        </div>

        {/* Content Body */}
        <div className="py-10 space-y-12 text-slate-800 leading-relaxed text-sm sm:text-base">
          
          {/* Section 1: Product Positioning */}
          <section className="space-y-4">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <span className="w-7 h-7 rounded-lg bg-emerald-100 text-emerald-800 flex items-center justify-center text-xs font-black">1</span>
              <span>The Permission-Based Relationship Position</span>
            </h2>
            <div className="p-5 rounded-[15px] bg-slate-50 border border-slate-200 space-y-3">
              <p className="font-bold text-slate-900">
                Businesses pay to build permission-based relationships. Users grant permission to connect with businesses they choose, and are rewarded for verified participation.
              </p>
              <p className="text-xs text-slate-600">
                NELO is strictly <strong>not a contact-selling service</strong>. Users never sell phone numbers or contacts. Users grant a revocable permission. What a business acquires is a consented relationship, and the evidence of success is connection retention — not a raw count of paid sign-ups.
              </p>
            </div>
          </section>

          {/* Section 2: Core Rule & Clearance Window */}
          <section className="space-y-4">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <span className="w-7 h-7 rounded-lg bg-emerald-100 text-emerald-800 flex items-center justify-center text-xs font-black">2</span>
              <span>The Core Retention &amp; Reward Rule</span>
            </h2>
            <p>
              A reward is earned strictly by a connection that <strong>holds</strong>, not by a contact that is handed over.
            </p>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-2">
              <div className="p-4 rounded-[15px] border border-slate-200 bg-white space-y-1 shadow-sm">
                <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Reward Amount</span>
                <p className="text-2xl font-black text-emerald-700">₦25 per connection</p>
                <p className="text-xs text-slate-500">Credited to customer wallet upon clearance.</p>
              </div>

              <div className="p-4 rounded-[15px] border border-slate-200 bg-white space-y-1 shadow-sm">
                <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Clearance Window</span>
                <p className="text-2xl font-black text-slate-950">5 Clearance Days</p>
                <p className="text-xs text-slate-500">Required retention period (kEarningsClearanceDays = 5).</p>
              </div>
            </div>
            <p className="text-xs text-slate-500 italic pt-1">
              Confirming a contact sync credits ₦0.00 to available balance. It opens a pending clearance window. The reward is earned only if the window closes with the connection still standing.
            </p>
          </section>

          {/* Section 3: Binding Relationship Rules R1 to R9 */}
          <section className="space-y-6">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <span className="w-7 h-7 rounded-lg bg-emerald-100 text-emerald-800 flex items-center justify-center text-xs font-black">3</span>
              <span>Specific Governance Rules (R1 – R9)</span>
            </h2>

            <div className="space-y-4">
              
              <div className="p-5 rounded-[15px] border border-slate-200 bg-slate-50 space-y-2">
                <h3 className="font-extrabold text-slate-950 text-base flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-600" />
                  <span>R1 — A Confirmed Sync Credits Nothing Immediately</span>
                </h3>
                <p className="text-xs text-slate-600">
                  Confirming a sync opens a Pending Reward. Pending rewards are not withdrawable until the 5-day clearance window closes with the connection intact.
                </p>
              </div>

              <div className="p-5 rounded-[15px] border border-slate-200 bg-slate-50 space-y-2">
                <h3 className="font-extrabold text-slate-950 text-base flex items-center gap-2">
                  <AlertTriangle className="w-4 h-4 text-amber-600" />
                  <span>R2 — Customer Break Forfeits the Reward</span>
                </h3>
                <p className="text-xs text-slate-600">
                  If the customer unsyncs, blocks, or fails verification inside the 5-day clearance window, the pending ₦25 reward is forfeited immediately — not postponed.
                </p>
              </div>

              <div className="p-5 rounded-[15px] border border-slate-200 bg-slate-50 space-y-2">
                <h3 className="font-extrabold text-slate-950 text-base flex items-center gap-2">
                  <ShieldCheck className="w-4 h-4 text-emerald-600" />
                  <span>R3 — Business Disconnection Does Not Forfeit Customer Reward</span>
                </h3>
                <p className="text-xs text-slate-600">
                  If a business removes a customer during the clearance window, the reward is NOT forfeited. Only disconnections initiated by the customer cost them the reward.
                </p>
              </div>

              <div className="p-5 rounded-[15px] border border-slate-200 bg-slate-50 space-y-2">
                <h3 className="font-extrabold text-slate-950 text-base flex items-center gap-2">
                  <Lock className="w-4 h-4 text-emerald-600" />
                  <span>R4 — Cleared Money is Irrevocable</span>
                </h3>
                <p className="text-xs text-slate-600">
                  Once a reward clears after 5 days, it belongs permanently to the customer. There is no retroactive debit or clawback, even if the customer unsyncs later.
                </p>
              </div>

              <div className="p-5 rounded-[15px] border border-slate-200 bg-slate-50 space-y-2">
                <h3 className="font-extrabold text-slate-950 text-base flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-600" />
                  <span>R5 — One Reward Per Business, Ever</span>
                </h3>
                <p className="text-xs text-slate-600">
                  A customer can earn at most one reward from any given business across all time — including after a forfeited connection. Repeated sync/unsync cycling is prohibited.
                </p>
              </div>

              <div className="p-5 rounded-[15px] border border-slate-200 bg-slate-50 space-y-2">
                <h3 className="font-extrabold text-slate-950 text-base flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-600" />
                  <span>R6 — Pre-Action Forfeiture Warning</span>
                </h3>
                <p className="text-xs text-slate-600">
                  Any customer action that would forfeit a pending reward explicitly displays the exact amount being given up prior to final confirmation.
                </p>
              </div>

              <div className="p-5 rounded-[15px] border border-slate-200 bg-slate-50 space-y-2">
                <h3 className="font-extrabold text-slate-950 text-base flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-600" />
                  <span>R7 — Only Customer-Side Consented Syncs Earn Rewards</span>
                </h3>
                <p className="text-xs text-slate-600">
                  A business syncing from its own dashboard is the paying entity and does not open a reward for itself.
                </p>
              </div>

            </div>
          </section>

          {/* Section 4: Business Commercial Terms */}
          <section className="space-y-4">
            <h2 className="text-xl sm:text-2xl font-extrabold text-slate-950 flex items-center gap-2.5">
              <span className="w-7 h-7 rounded-lg bg-emerald-100 text-emerald-800 flex items-center justify-center text-xs font-black">4</span>
              <span>Commercial Terms for Registered Businesses</span>
            </h2>
            <div className="p-5 rounded-[15px] bg-emerald-50 border border-emerald-200 text-emerald-950 space-y-3">
              <h4 className="font-bold text-sm">Pay-Per-Held-Connection Structure (₦36 Total Cost)</h4>
              <p className="text-xs leading-relaxed">
                Businesses pay ₦36 per connection (₦25 customer reward + ₦11 platform fee). In accordance with Section 4.10 of the Handbook, if a connection is forfeited by a customer inside the clearance window, no customer reward is payable and the business is not charged the customer share.
              </p>
            </div>
          </section>

        </div>

      </main>

      <Footer />
    </div>
  );
}
