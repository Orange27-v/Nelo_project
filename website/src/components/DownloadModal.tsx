'use client';

import React, { useState } from 'react';
import { X, Smartphone, ArrowRight, CheckCircle2, Lock } from 'lucide-react';

interface DownloadModalProps {
  isOpen: boolean;
  onClose: () => void;
}

/**
 * DownloadModal Component.
 * Interactive registration and app download modal.
 */
export default function DownloadModal({ isOpen, onClose }: DownloadModalProps): React.JSX.Element | null {
  const [phoneNumber, setPhoneNumber] = useState<string>('');
  const [step, setStep] = useState<'phone' | 'otp' | 'success'>('phone');
  const [otpCode, setOtpCode] = useState<string>('');
  const [selectedRole, setSelectedRole] = useState<'customer' | 'business'>('customer');

  if (!isOpen) return null;

  const handleSendOtp = (e: React.FormEvent): void => {
    e.preventDefault();
    if (phoneNumber.length >= 10) {
      setStep('otp');
    }
  };

  const handleVerifyOtp = (e: React.FormEvent): void => {
    e.preventDefault();
    if (otpCode.length === 4) {
      setStep('success');
    }
  };

  const resetModal = (): void => {
    setStep('phone');
    setPhoneNumber('');
    setOtpCode('');
    onClose();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/80 backdrop-blur-sm animate-fadeIn">
      <div className="bg-white rounded-[15px] max-w-md w-full p-6 sm:p-8 shadow-2xl relative overflow-hidden border border-slate-100">
        
        {/* Close Button */}
        <button
          type="button"
          onClick={resetModal}
          className="absolute top-5 right-5 p-2 rounded-full text-slate-400 hover:text-slate-900 hover:bg-slate-100 transition-colors"
        >
          <X className="w-5 h-5" />
        </button>

        {/* Modal Header */}
        <div className="text-center space-y-2 mb-6">
          <div className="w-12 h-12 rounded-[15px] bg-lime-400/20 text-slate-950 flex items-center justify-center mx-auto mb-3">
            <Smartphone className="w-6 h-6 text-emerald-800" />
          </div>
          
          <h3 className="text-2xl font-extrabold text-slate-950">
            {step === 'success' ? 'Welcome to NELO!' : 'Get Started with NELO'}
          </h3>
          
          <p className="text-xs text-slate-500">
            {step === 'phone' && 'Enter your mobile number to start connecting & earning rewards.'}
            {step === 'otp' && `Enter the 4-digit verification code sent to +234 ${phoneNumber}`}
            {step === 'success' && 'Your phone line is verified. Download the mobile app to launch!'}
          </p>
        </div>

        {/* Form Steps */}
        {step === 'phone' && (
          <form onSubmit={handleSendOtp} className="space-y-4">
            
            {/* Account Role Toggle */}
            <div className="flex bg-slate-100 p-1 rounded-full text-xs font-bold mb-4">
              <button
                type="button"
                onClick={() => setSelectedRole('customer')}
                className={`flex-1 py-2 rounded-full text-center transition-all ${
                  selectedRole === 'customer' ? 'bg-slate-950 text-white shadow' : 'text-slate-600'
                }`}
              >
                Customer (Earn Rewards)
              </button>
              <button
                type="button"
                onClick={() => setSelectedRole('business')}
                className={`flex-1 py-2 rounded-full text-center transition-all ${
                  selectedRole === 'business' ? 'bg-slate-950 text-white shadow' : 'text-slate-600'
                }`}
              >
                Business (Grow)
              </button>
            </div>

            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">
                Mobile Phone Number
              </label>
              <div className="flex items-center border border-slate-300 rounded-xl px-3 py-2.5 bg-slate-50 focus-within:bg-white focus-within:border-slate-950 transition">
                <span className="text-xs font-bold text-slate-500 pr-2 border-r border-slate-300">
                  🇳🇬 +234
                </span>
                <input
                  type="tel"
                  required
                  placeholder="801 234 5678"
                  value={phoneNumber}
                  onChange={(e) => setPhoneNumber(e.target.value)}
                  className="w-full pl-3 bg-transparent text-sm font-bold text-slate-900 focus:outline-none"
                />
              </div>
            </div>

            <button
              type="submit"
              className="pill-btn-dark w-full justify-center py-3.5 mt-2"
            >
              <span>Send OTP Verification</span>
              <ArrowRight className="w-4 h-4 text-lime-400" />
            </button>

            <div className="pt-4 border-t border-slate-100 flex items-center justify-center gap-2 text-[11px] font-semibold text-slate-500">
              <Lock className="w-3.5 h-3.5 text-emerald-600" />
              <span>SMS &amp; Mobile Phone Verification Gateway</span>
            </div>
          </form>
        )}

        {step === 'otp' && (
          <form onSubmit={handleVerifyOtp} className="space-y-4">
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1 text-center">
                4-Digit Verification Code
              </label>
              <input
                type="text"
                maxLength={4}
                required
                placeholder="1 2 3 4"
                value={otpCode}
                onChange={(e) => setOtpCode(e.target.value)}
                className="w-full text-center tracking-[1em] text-2xl font-black py-3 border border-slate-300 rounded-xl bg-slate-50 focus:bg-white focus:border-slate-950 focus:outline-none"
              />
            </div>

            <button
              type="submit"
              className="pill-btn-dark w-full justify-center py-3.5"
            >
              <span>Verify &amp; Create Profile</span>
              <CheckCircle2 className="w-4 h-4 text-lime-400" />
            </button>

            <button
              type="button"
              onClick={() => setStep('phone')}
              className="w-full text-center text-xs font-bold text-slate-500 hover:text-slate-900"
            >
              Change Phone Number
            </button>
          </form>
        )}

        {step === 'success' && (
          <div className="space-y-6 text-center">
            <div className="p-4 rounded-[15px] bg-emerald-50 border border-emerald-200 text-emerald-900 text-xs font-semibold">
              🎉 Phone line verified! You are registered for {selectedRole === 'customer' ? 'Customer Rewards' : 'Business Campaigns'}.
            </div>

            <div className="grid grid-cols-2 gap-3">
              <button
                type="button"
                onClick={resetModal}
                className="pill-btn-dark text-xs py-3 justify-center"
              >
                <span>Google Play</span>
              </button>
              <button
                type="button"
                onClick={resetModal}
                className="pill-btn-dark text-xs py-3 justify-center"
              >
                <span>App Store</span>
              </button>
            </div>

            <button
              type="button"
              onClick={resetModal}
              className="w-full pill-btn-lime justify-center py-3 text-xs font-extrabold"
            >
              <span>Continue to Web Marketplace</span>
            </button>
          </div>
        )}

      </div>
    </div>
  );
}
