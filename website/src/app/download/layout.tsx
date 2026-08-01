import type { Metadata } from 'next';

export const metadata: Metadata = {
  title: 'Get the app',
  description:
    'Release status for the Nelo Marketplace app on Android and iOS, and what the app does when it lands.',
  alternates: {
    canonical: '/download',
  },
  openGraph: {
    title: 'Get the Nelo app',
    description: 'Release status for Nelo Marketplace on Android and iOS.',
    url: '/download',
    siteName: 'Nelo Marketplace',
    type: 'website',
  },
};

export default function DownloadLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return <>{children}</>;
}
