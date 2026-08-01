import type { Metadata, Viewport } from 'next';
import { Urbanist } from 'next/font/google';
import './globals.css';
import { SITE_URL } from '@/lib/constants';

/**
 * Self-hosted by next/font — no request to fonts.googleapis.com, no layout
 * shift. Exposed as a CSS variable so `--font-sans` in globals.css can consume
 * it.
 */
const urbanist = Urbanist({
  subsets: ['latin'],
  display: 'swap',
  variable: '--font-urbanist',
});

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: 'Nelo Marketplace — Choose your connections. Keep your rewards.',
    template: '%s — Nelo Marketplace',
  },
  description:
    'Connect with local businesses you actually choose. Every connection that lasts is worth ₦25, and nothing is shared without your say-so.',
  keywords: [
    'Nelo',
    'permission-based marketing',
    'consented contact exchange',
    'customer relationships',
    'Nigeria',
    'local business marketplace',
  ],
  alternates: {
    canonical: '/',
  },
  openGraph: {
    title: 'Nelo Marketplace — Choose your connections. Keep your rewards.',
    description:
      'Connect with local businesses you actually choose. Every connection that lasts is worth ₦25.',
    url: '/',
    siteName: 'Nelo Marketplace',
    locale: 'en_NG',
    type: 'website',
  },
  twitter: {
    card: 'summary_large_image',
    title: 'Nelo Marketplace — Choose your connections. Keep your rewards.',
    description:
      'Connect with local businesses you actually choose. Every connection that lasts is worth ₦25.',
  },
};

export const viewport: Viewport = {
  themeColor: [
    { media: '(prefers-color-scheme: light)', color: '#FFFFFF' },
    { media: '(prefers-color-scheme: dark)', color: '#0A0F14' },
  ],
  colorScheme: 'light',
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={urbanist.variable}>
      <body className="bg-surface text-ink font-sans antialiased">{children}</body>
    </html>
  );
}
