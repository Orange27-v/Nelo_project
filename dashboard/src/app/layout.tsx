import type { Metadata, Viewport } from 'next';
import { Geist_Mono, Open_Sans } from 'next/font/google';

import { Toaster } from '@/components/ui/sonner';
import './globals.css';

// Self-hosted by next/font, so there is no request to Google and no layout
// shift while it loads.
const openSans = Open_Sans({
  subsets: ['latin'],
  display: 'swap',
  variable: '--font-open-sans',
});

// Kept for amounts and identifiers, where a fixed width is easier to compare.
const geistMono = Geist_Mono({ subsets: ['latin'], variable: '--font-geist-mono' });

export const metadata: Metadata = {
  title: {
    default: 'Nelo Admin',
    template: '%s · Nelo Admin',
  },
  description: 'Administration console for the Nelo marketplace.',

  // The marketing site invites crawlers; this console should not be indexed.
  robots: { index: false, follow: false, nocache: true },
};

export const viewport: Viewport = {
  themeColor: '#017A48',
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    /*
     * The font variables go on <html>, not <body>.
     *
     * globals.css applies `font-sans` to the html element, and that resolves
     * `var(--font-open-sans)`. Defining the variable on body leaves it
     * undefined where it is read, so the family silently falls back to
     * system-ui and body inherits that — the font loads and is never used.
     */
    <html
      lang="en"
      className={`${openSans.variable} ${geistMono.variable}`}
      suppressHydrationWarning
    >
      <body className="antialiased">
        {children}
        <Toaster position="bottom-right" />
      </body>
    </html>
  );
}
