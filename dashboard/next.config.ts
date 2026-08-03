import type { NextConfig } from 'next';

/**
 * Deliberately almost empty.
 *
 * In particular there is NO rewrite to the Laravel API. A rewrite is a raw
 * network passthrough: the browser's request would reach the backend with no
 * opportunity for this server to attach a bearer token from an httpOnly
 * cookie, and a catch-all rewrite to an admin API is an open proxy wearing
 * this origin's clothes. All backend calls go through src/lib/api.ts, which
 * runs on the server and exposes one function per permitted operation.
 */
const nextConfig: NextConfig = {};

export default nextConfig;
