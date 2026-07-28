'use client';

import React, { useState } from 'react';
import { Calculator, ArrowRight } from 'lucide-react';

interface InteractiveSimulatorProps {
  activeMode: 'customer' | 'business';
  onOpenDownloadModal: () => void;
}

/**
 * InteractiveSimulator Component.
 * Inspired by the calculator widget in reference layout.
 * Allows interactive calculation of rewards (customer) or lead acquisition reach (business).
 */
export default function InteractiveSimulator({ activeMode, onOpenDownloadModal }: InteractiveSimulatorProps): React.JSX.Element {
  // Customer State
  const [dailySyncs, setDailySyncs] = useState<number>(15);
  
  // Business State
  const [targetContacts, setTargetContacts] = useState<number>(250);

  // Customer Rewards Calculations (₦25 reward per retained connection)
  const perSyncReward = 25; 
  const dailyEarning = dailySyncs * perSyncReward;
  const monthlyEarning = dailyEarning * 30;
  const yearlyEarning = dailyEarning * 365;

  // Business Cost Calculations
  const perSyncCost = 36; // ₦36
  const totalCampaignCost = targetContacts * perSyncCost;
  const customerPayoutTotal = targetContacts * 25;
  const platformFeeTotal = targetContacts * 11;

  return (
    <section id="simulator" className="py-24 bg-slate-100 relative overflow-hidden">
      <div className="max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12">
        
        {/* Header Title */}
        <div className="text-center max-w-3xl mx-auto space-y-4 mb-16">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-slate-900 text-lime-400 text-xs font-bold uppercase tracking-wider">
            <Calculator className="w-3.5 h-3.5" />
            <span>Interactive Simulator</span>
          </div>

          <h2 className="text-2xl sm:text-4xl lg:text-5xl font-extrabold text-slate-950 tracking-tight">
            Calculate your potential rewards <br className="hidden sm:inline" />
            <span className="text-emerald-700">and audience growth.</span>
          </h2>
          
          <p className="text-slate-600 text-xs sm:text-base lg:text-lg">
            Use the slider below to project your monthly earnings from retained connections as a customer or calculate your verified audience growth as a merchant.
          </p>
        </div>

        {/* Main Simulator Card */}
        <div className="bg-white rounded-[15px] p-6 sm:p-12 shadow-2xl border border-slate-200/80 max-w-4xl mx-auto">
          
          {activeMode === 'customer' ? (
            /* Customer Rewards Calculator */
            <div className="space-y-10">
              
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-6 border-b border-slate-100">
                <div>
                  <h3 className="text-xl font-bold text-slate-900">
                    Customer Rewards Calculator
                  </h3>
                  <p className="text-slate-500 text-xs sm:text-sm">
                    Based on ₦25 reward per retained connection.
                  </p>
                </div>
                <span className="self-start sm:self-auto px-4 py-1.5 bg-emerald-50 text-emerald-700 font-extrabold text-sm rounded-full border border-emerald-200">
                  ₦25 / Connection Fixed Rate
                </span>
              </div>

              {/* Range Slider Container */}
              <div className="space-y-4">
                <div className="flex justify-between items-center text-xs sm:text-sm font-bold text-slate-700">
                  <span>Daily Connections:</span>
                  <span className="text-xs sm:text-xl font-black text-emerald-600 bg-emerald-50 px-2.5 py-1 sm:px-4 sm:py-1 rounded-xl border border-emerald-200">
                    {dailySyncs} connections / day
                  </span>
                </div>

                <input
                  type="range"
                  min={1}
                  max={100}
                  value={dailySyncs}
                  onChange={(e) => setDailySyncs(Number(e.target.value))}
                  className="w-full h-3 bg-slate-200 rounded-lg appearance-none cursor-pointer accent-slate-900"
                />

                <div className="flex justify-between text-[9px] sm:text-xs font-semibold text-slate-400">
                  <span>1 Conn / day</span>
                  <span>50 Conns / day</span>
                  <span>100 Conns / day</span>
                </div>
              </div>

              {/* Calculated Outputs Cards */}
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-6 pt-4">
                
                <div className="p-6 rounded-[15px] bg-slate-50 border border-slate-100 text-center space-y-1">
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">
                    Daily Rewards
                  </p>
                  <p className="text-3xl font-black text-slate-900">
                    ₦{dailyEarning.toLocaleString()}
                  </p>
                  <p className="text-[11px] text-slate-500 font-medium">Credited to wallet</p>
                </div>

                <div className="p-6 rounded-[15px] bg-lime-400 text-slate-950 text-center space-y-1 shadow-lg transform sm:scale-105">
                  <p className="text-xs font-extrabold text-slate-950/70 uppercase tracking-wider">
                    Estimated Monthly
                  </p>
                  <p className="text-4xl font-black text-slate-950">
                    ₦{monthlyEarning.toLocaleString()}
                  </p>
                  <p className="text-[11px] font-bold text-slate-950/80">30 days projection</p>
                </div>

                <div className="p-6 rounded-[15px] bg-slate-50 border border-slate-100 text-center space-y-1">
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">
                    Yearly Potential
                  </p>
                  <p className="text-3xl font-black text-slate-900">
                    ₦{yearlyEarning.toLocaleString()}
                  </p>
                  <p className="text-[11px] text-slate-500 font-medium">365 days projection</p>
                </div>

              </div>

              {/* CTA Pill */}
              <div className="pt-4 flex justify-center">
                <button
                  type="button"
                  onClick={onOpenDownloadModal}
                  className="pill-btn-dark px-10 py-4 text-base"
                >
                  <span>Start Earning ₦{monthlyEarning.toLocaleString()} / Mo Now</span>
                  <ArrowRight className="w-5 h-5 text-lime-400" />
                </button>
              </div>

            </div>
          ) : (
            /* Business Audience Reach Calculator */
            <div className="space-y-10">
              
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-6 border-b border-slate-100">
                <div>
                  <h3 className="text-xl font-bold text-slate-900">
                    Business Campaign Reach Calculator
                  </h3>
                  <p className="text-slate-500 text-xs sm:text-sm">
                    Calculate cost for acquiring targeted, permission-based customer connections.
                  </p>
                </div>
                <span className="self-start sm:self-auto px-4 py-1.5 bg-slate-900 text-lime-400 font-extrabold text-sm rounded-full">
                  ₦36 / Connection Pay-As-You-Go
                </span>
              </div>

              {/* Range Slider Container */}
              <div className="space-y-4">
                <div className="flex justify-between items-center text-xs sm:text-sm font-bold text-slate-700">
                  <span>Targeted Customers to Connect:</span>
                  <span className="text-xs sm:text-xl font-black text-slate-950 bg-slate-100 px-2.5 py-1 sm:px-4 sm:py-1 rounded-xl border border-slate-200">
                    {targetContacts.toLocaleString()} Contacts
                  </span>
                </div>

                <input
                  type="range"
                  min={50}
                  max={5000}
                  step={50}
                  value={targetContacts}
                  onChange={(e) => setTargetContacts(Number(e.target.value))}
                  className="w-full h-3 bg-slate-200 rounded-lg appearance-none cursor-pointer accent-slate-900"
                />

                <div className="flex justify-between text-[9px] sm:text-xs font-semibold text-slate-400">
                  <span>50 Contacts</span>
                  <span>2,500 Contacts</span>
                  <span>5,000 Contacts</span>
                </div>
              </div>

              {/* Calculated Outputs Cards */}
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-6 pt-4">
                
                <div className="p-6 rounded-[15px] bg-slate-50 border border-slate-100 text-center space-y-1">
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">
                    Total Campaign Cost
                  </p>
                  <p className="text-3xl font-black text-slate-900">
                    ₦{totalCampaignCost.toLocaleString()}
                  </p>
                  <p className="text-[11px] text-slate-500 font-medium">@ ₦36 / connection</p>
                </div>

                <div className="p-6 rounded-[15px] bg-emerald-700 text-white text-center space-y-1 shadow-lg transform sm:scale-105">
                  <p className="text-xs font-extrabold text-emerald-200 uppercase tracking-wider">
                    Paid to Customers
                  </p>
                  <p className="text-4xl font-black text-white">
                    ₦{customerPayoutTotal.toLocaleString()}
                  </p>
                  <p className="text-[11px] font-bold text-emerald-200">₦25 per user reward</p>
                </div>

                <div className="p-6 rounded-[15px] bg-slate-50 border border-slate-100 text-center space-y-1">
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">
                    Platform Fee (30%)
                  </p>
                  <p className="text-3xl font-black text-slate-900">
                    ₦{platformFeeTotal.toLocaleString()}
                  </p>
                  <p className="text-[11px] text-slate-500 font-medium">₦11 service charge</p>
                </div>

              </div>

              {/* CTA Pill */}
              <div className="pt-4 flex justify-center">
                <button
                  type="button"
                  onClick={onOpenDownloadModal}
                  className="pill-btn-dark px-10 py-4 text-base"
                >
                  <span>Launch Campaign for {targetContacts.toLocaleString()} Contacts</span>
                  <ArrowRight className="w-5 h-5 text-lime-400" />
                </button>
              </div>

            </div>
          )}

        </div>

      </div>
    </section>
  );
}
