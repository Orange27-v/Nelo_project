import React from 'react';
import Navbar from '@/components/Navbar';
import HeroSection from '@/components/HeroSection';
import ForUsers from '@/components/ForUsers';
import RewardRule from '@/components/RewardRule';
import ForBusinesses from '@/components/ForBusinesses';
import StatusAds from '@/components/StatusAds';
import SecurityTrust from '@/components/SecurityTrust';
import GetTheApp from '@/components/GetTheApp';
import Footer from '@/components/Footer';
import RevealOnScroll from '@/components/RevealOnScroll';

/**
 * Nelo Marketplace landing page.
 *
 * A server component — only Navbar, StatusAds and the calculator inside
 * ForBusinesses are client islands. The previous version marked the whole page
 * `'use client'`, which shipped every static section as client JavaScript.
 */
export default function Home(): React.JSX.Element {
  return (
    <>
      <Navbar />
      <main id="main">
        <HeroSection />
        <ForUsers />
        <RewardRule />
        <ForBusinesses />
        <StatusAds />
        <SecurityTrust />
        <GetTheApp />
      </main>
      <Footer />
      <RevealOnScroll />
    </>
  );
}
