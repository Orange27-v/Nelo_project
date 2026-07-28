import type { Metadata } from 'next';
import { Urbanist } from 'next/font/google';
import './globals.css';

const urbanist = Urbanist({
  subsets: ['latin'],
  variable: '--font-sans',
  display: 'swap',
  fallback: ['system-ui', '-apple-system', 'BlinkMacSystemFont', 'Segoe UI', 'Roboto', 'sans-serif'],
});

export const metadata: Metadata = {
  title: 'NELO Marketplace — Build Permission-Based Customer Relationships',
  description: 'The permission-based customer relationship platform. Connect with verified businesses, earn rewards for retained connections, and grow your targeted local audience.',
  keywords: ['NELO', 'customer relationships', 'permission marketing', 'contact sync', 'earn rewards Nigeria', 'business growth', 'status video ads'],
  openGraph: {
    title: 'NELO Marketplace — Build Permission-Based Customer Relationships',
    description: 'Permission-based customer connection & verified marketplace.',
    url: 'https://nelomarketplace.com',
    siteName: 'NELO Marketplace',
    type: 'website',
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={urbanist.variable}>
      <body className="antialiased bg-white text-slate-950 min-h-screen">
        {children}
      </body>
    </html>
  );
}
