import type { Metadata } from 'next';

export const metadata: Metadata = {
  title: 'Download NELO — Get the App on Android & iOS',
  description:
    'Download the NELO Marketplace app on Google Play (Android) or the Apple App Store (iOS). Earn ₦25 per retained connection, view status video ads, and sync with verified local merchants.',
  keywords: [
    'NELO download',
    'NELO app',
    'download NELO Nigeria',
    'permission marketing app',
    'earn money Nigeria',
    'customer rewards app',
  ],
  openGraph: {
    title: 'Download NELO — Get the App on Android & iOS',
    description: 'Download the NELO Marketplace app and start earning ₦25 per retained connection.',
    url: 'https://nelomarketplace.com/download',
    siteName: 'NELO Marketplace',
    type: 'website',
  },
};

export default function DownloadPageLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return <>{children}</>;
}
