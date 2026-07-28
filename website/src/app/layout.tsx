import type { Metadata } from 'next';
import './globals.css';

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
    <html lang="en">
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
        <link href="https://fonts.googleapis.com/css2?family=Urbanist:ital,wght@0,300..900;1,300..900&display=swap" rel="stylesheet" />
      </head>
      <body className="antialiased bg-white text-slate-950 min-h-screen">
        {children}
      </body>
    </html>
  );
}
