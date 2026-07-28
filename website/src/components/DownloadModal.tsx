'use client';

import React, { useState } from 'react';
import Image from 'next/image';
import { X, Star, ShieldCheck, Smartphone, CheckCircle2, Award, Zap } from 'lucide-react';

interface DownloadModalProps {
  isOpen: boolean;
  onClose: () => void;
}

/**
 * App Store & Google Play Store Landing Showcase Component.
 * Provides dummy official iOS App Store & Android Google Play Store landing pages for NELO Marketplace.
 */
export default function DownloadModal({ isOpen, onClose }: DownloadModalProps): React.JSX.Element | null {
  const [storeTab, setStoreTab] = useState<'appstore' | 'playstore'>('playstore');
  const [downloading, setDownloading] = useState<boolean>(false);
  const [downloadSuccess, setDownloadSuccess] = useState<boolean>(false);

  if (!isOpen) return null;

  const handleSimulateDownload = (): void => {
    setDownloading(true);
    setTimeout(() => {
      setDownloading(false);
      setDownloadSuccess(true);
    }, 1800);
  };

  const handleReset = (): void => {
    setDownloadSuccess(false);
    setDownloading(false);
    onClose();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/80 backdrop-blur-md animate-fadeIn">
      <div className="bg-white rounded-[15px] max-w-xl w-full p-6 sm:p-8 shadow-md relative overflow-hidden border border-slate-200">
        
        {/* Close Button */}
        <button
          type="button"
          onClick={handleReset}
          className="absolute top-5 right-5 p-2 rounded-full text-slate-400 hover:text-slate-900 hover:bg-slate-100 transition-colors"
        >
          <X className="w-5 h-5" />
        </button>

        {/* Store Selection Toggle Tabs */}
        <div className="flex bg-slate-100 p-1.5 rounded-[15px] mb-6">
          <button
            type="button"
            onClick={() => { setStoreTab('playstore'); setDownloadSuccess(false); }}
            className={`flex-1 flex items-center justify-center gap-2 py-2.5 rounded-[12px] text-xs font-extrabold transition-all ${
              storeTab === 'playstore'
                ? 'bg-slate-950 text-white shadow-md'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            <svg className="w-4 h-4" viewBox="0 0 24 24" fill="none">
              <path d="M3.609 1.814L13.792 12 3.61 22.186a1.44 1.44 0 01-.61-.986V2.8a1.44 1.44 0 01.609-.986z" fill="#00D2FF"/>
              <path d="M17.156 8.636l-3.364 3.364 3.364 3.364 3.82-2.17a1.42 1.42 0 000-2.388l-3.82-2.17z" fill="#FFD000"/>
              <path d="M3.609 1.814L13.792 12l3.364-3.364L5.344.409a1.42 1.42 0 00-1.735 1.405z" fill="#00F076"/>
              <path d="M13.792 12L3.609 22.186A1.42 1.42 0 005.344 23.591l11.812-6.591-3.364-3.364z" fill="#FF3A44"/>
            </svg>
            <span>Google Play (Android)</span>
          </button>

          <button
            type="button"
            onClick={() => { setStoreTab('appstore'); setDownloadSuccess(false); }}
            className={`flex-1 flex items-center justify-center gap-2 py-2.5 rounded-[12px] text-xs font-extrabold transition-all ${
              storeTab === 'appstore'
                ? 'bg-slate-950 text-white shadow-md'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            <svg className="w-4 h-4 fill-current" viewBox="0 0 24 24">
              <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 4.02c.64-.78 1.08-1.85.96-2.92-.93.04-2.06.62-2.73 1.4-.6.69-1.12 1.79-.98 2.85 1.04.08 2.11-.55 2.75-1.33z"/>
            </svg>
            <span>Apple App Store (iPhone)</span>
          </button>
        </div>

        {/* Store Landing Header */}
        <div className="flex items-start gap-4 pb-6 border-b border-slate-100">
          <div className="w-16 h-16 rounded-[15px] bg-slate-950 p-2 shrink-0 border border-slate-800 shadow-md relative">
            <Image
              src="/logo.svg"
              alt="NELO App Logo"
              fill
              className="object-contain p-1"
            />
          </div>

          <div className="flex-1">
            <h3 className="text-xl sm:text-2xl font-black text-slate-950">
              NELO Marketplace
            </h3>
            <p className="text-xs font-bold text-emerald-700">
              {storeTab === 'playstore' ? 'NELO Technologies Ltd · Business' : 'NELO Marketplace Inc. · #1 in Business'}
            </p>

            <div className="flex items-center gap-4 mt-2 text-xs font-semibold text-slate-600">
              <div className="flex items-center gap-1">
                <span className="font-extrabold text-slate-950">4.9</span>
                <div className="flex text-amber-500">
                  <Star className="w-3.5 h-3.5 fill-current" />
                </div>
                <span>(12.8K)</span>
              </div>

              <span>·</span>
              <span>{storeTab === 'playstore' ? '100K+ Downloads' : 'Rated 4+'}</span>
              <span>·</span>
              <span className="text-emerald-700 font-bold">Free</span>
            </div>
          </div>
        </div>

        {/* Store Content View */}
        <div className="py-6 space-y-5">
          
          {/* Key Features Banner */}
          <div className="grid grid-cols-3 gap-2 text-center">
            <div className="p-3 rounded-[15px] bg-slate-50 border border-slate-100">
              <Award className="w-5 h-5 text-emerald-600 mx-auto mb-1" />
              <p className="text-[10px] font-bold text-slate-400 uppercase">Rewards</p>
              <p className="text-xs font-extrabold text-slate-950">₦25 / Connection</p>
            </div>

            <div className="p-3 rounded-[15px] bg-slate-50 border border-slate-100">
              <ShieldCheck className="w-5 h-5 text-emerald-600 mx-auto mb-1" />
              <p className="text-[10px] font-bold text-slate-400 uppercase">Security</p>
              <p className="text-xs font-extrabold text-slate-950">OTP Verified</p>
            </div>

            <div className="p-3 rounded-[15px] bg-slate-50 border border-slate-100">
              <Zap className="w-5 h-5 text-emerald-600 mx-auto mb-1" />
              <p className="text-[10px] font-bold text-slate-400 uppercase">Payouts</p>
              <p className="text-xs font-extrabold text-slate-950">Instant Bank</p>
            </div>
          </div>

          {/* Store Description & Highlights */}
          <div className="space-y-2 text-xs text-slate-600">
            <p className="font-semibold text-slate-800">
              {storeTab === 'playstore' 
                ? 'Official Android app for NELO Marketplace. Earn ₦25 per retained customer connection, view 24-hour status video ads, and sync with local merchants.'
                : 'Official iOS application designed for iPhone & iPad. Build permission-based customer relationships, claim rewards, and verify phone security.'
              }
            </p>
            
            <div className="pt-2 flex flex-wrap gap-2">
              <span className="px-2.5 py-1 rounded-full bg-emerald-50 text-emerald-800 font-bold text-[10px] border border-emerald-200">
                ✓ Android 8.0+ / iOS 15.0+ Compatible
              </span>
              <span className="px-2.5 py-1 rounded-full bg-lime-100 text-slate-950 font-bold text-[10px] border border-lime-300">
                ✓ 100% Consented Exchange
              </span>
            </div>
          </div>

          {/* Simulated Installation Progress or CTA */}
          {downloadSuccess ? (
            <div className="p-4 rounded-[15px] bg-emerald-50 border border-emerald-300 text-emerald-950 text-center space-y-2 animate-fadeIn">
              <CheckCircle2 className="w-8 h-8 text-emerald-600 mx-auto" />
              <h4 className="font-extrabold text-sm">App Installation Initiated!</h4>
              <p className="text-xs text-emerald-800">
                {storeTab === 'playstore' 
                  ? 'Downloading NELO Marketplace APK via Google Play Store Gateway...' 
                  : 'Installing NELO Marketplace on your iPhone via App Store TestFlight...'}
              </p>
              <button
                type="button"
                onClick={handleReset}
                className="pill-btn-dark text-xs px-4 py-2 mt-2"
              >
                Done
              </button>
            </div>
          ) : (
            <div className="pt-2">
              <button
                type="button"
                onClick={handleSimulateDownload}
                disabled={downloading}
                className="w-full pill-btn-dark justify-center py-4 text-xs font-black text-white shadow-sm"
              >
                {downloading ? (
                  <span className="flex items-center gap-2">
                    <span className="w-4 h-4 border-2 border-white border-t-transparent rounded-full animate-spin"></span>
                    <span>Downloading from {storeTab === 'playstore' ? 'Google Play' : 'App Store'}...</span>
                  </span>
                ) : (
                  <span className="flex items-center justify-center gap-2">
                    {storeTab === 'playstore' ? (
                      <svg className="w-5 h-5" viewBox="0 0 24 24" fill="none">
                        <path d="M3.609 1.814L13.792 12 3.61 22.186a1.44 1.44 0 01-.61-.986V2.8a1.44 1.44 0 01.609-.986z" fill="#00D2FF"/>
                        <path d="M17.156 8.636l-3.364 3.364 3.364 3.364 3.82-2.17a1.42 1.42 0 000-2.388l-3.82-2.17z" fill="#FFD000"/>
                        <path d="M3.609 1.814L13.792 12l3.364-3.364L5.344.409a1.42 1.42 0 00-1.735 1.405z" fill="#00F076"/>
                        <path d="M13.792 12L3.609 22.186A1.42 1.42 0 005.344 23.591l11.812-6.591-3.364-3.364z" fill="#FF3A44"/>
                      </svg>
                    ) : (
                      <svg className="w-5 h-5 fill-current text-white" viewBox="0 0 24 24">
                        <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 4.02c.64-.78 1.08-1.85.96-2.92-.93.04-2.06.62-2.73 1.4-.6.69-1.12 1.79-.98 2.85 1.04.08 2.11-.55 2.75-1.33z"/>
                      </svg>
                    )}
                    <span>
                      {storeTab === 'playstore' ? 'GET IT ON Google Play' : 'DOWNLOAD ON App Store'}
                    </span>
                  </span>
                )}
              </button>
            </div>
          )}

          {/* Micro Legal & Privacy Footnote */}
          <div className="pt-3 border-t border-slate-100 flex items-center justify-between text-[10px] font-semibold text-slate-400">
            <div className="flex items-center gap-1">
              <Smartphone className="w-3.5 h-3.5 text-slate-500" />
              <span>Official Mobile Application</span>
            </div>
            <span>Version 2.4.0 (Latest Release)</span>
          </div>

        </div>

      </div>
    </div>
  );
}
