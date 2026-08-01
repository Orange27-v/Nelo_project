import type { NextConfig } from 'next';

/**
 * No `images.remotePatterns` — every image on the site is local now. The
 * previous config allowed images.unsplash.com for a decorative section
 * background that pulled a 2000px photo from a third-party origin to sit at
 * 20% opacity behind the copy.
 */
const nextConfig: NextConfig = {};

export default nextConfig;
