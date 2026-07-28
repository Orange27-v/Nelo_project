'use client';

import React, { useState } from 'react';
import Navbar from '@/components/Navbar';
import HeroSection from '@/components/HeroSection';
import RoleOverviewSection from '@/components/RoleOverviewSection';
import InteractiveSimulator from '@/components/InteractiveSimulator';
import ReelsShowcase from '@/components/ReelsShowcase';
import SecurityTrust from '@/components/SecurityTrust';
import Footer from '@/components/Footer';
import DownloadModal from '@/components/DownloadModal';

/**
 * NELO Main Web Application Landing Page.
 * Built around permission-based customer relationships and retained connection rewards.
 */
export default function Home(): React.JSX.Element {
  const [activeMode, setActiveMode] = useState<'customer' | 'business'>('customer');
  const [downloadModalOpen, setDownloadModalOpen] = useState<boolean>(false);

  const handleOpenDownloadModal = (): void => {
    setDownloadModalOpen(true);
  };

  const handleCloseDownloadModal = (): void => {
    setDownloadModalOpen(false);
  };

  return (
    <main className="min-h-screen relative flex flex-col bg-white">
      {/* Navigation Bar */}
      <Navbar
        activeMode={activeMode}
        setActiveMode={setActiveMode}
        onOpenDownloadModal={handleOpenDownloadModal}
      />

      {/* Hero Section */}
      <HeroSection
        activeMode={activeMode}
        onOpenDownloadModal={handleOpenDownloadModal}
      />

      {/* Role Overview (Customer vs Business Workflow) */}
      <RoleOverviewSection
        activeMode={activeMode}
        setActiveMode={setActiveMode}
        onOpenDownloadModal={handleOpenDownloadModal}
      />

      {/* Interactive Calculator Simulator */}
      <InteractiveSimulator
        activeMode={activeMode}
        onOpenDownloadModal={handleOpenDownloadModal}
      />

      {/* Short Video Status Ads Feed (Reels) */}
      <ReelsShowcase
        onOpenDownloadModal={handleOpenDownloadModal}
      />

      {/* OTP Security & Trust Section */}
      <SecurityTrust />

      {/* Footer */}
      <Footer
        onOpenDownloadModal={handleOpenDownloadModal}
      />

      {/* Registration & App Download Modal */}
      <DownloadModal
        isOpen={downloadModalOpen}
        onClose={handleCloseDownloadModal}
      />
    </main>
  );
}
