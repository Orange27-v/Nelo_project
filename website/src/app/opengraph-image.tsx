import { ImageResponse } from 'next/og';

export const alt = 'Nelo Marketplace — Choose your connections. Keep your rewards.';
export const size = { width: 1200, height: 630 };
export const contentType = 'image/png';

/**
 * Social share card. Generated at build time.
 *
 * The site declared `openGraph` metadata but had no image to go with it, so
 * every shared link rendered as a bare text card.
 */
export default function Image() {
  return new ImageResponse(
    (
      <div
        style={{
          width: '100%',
          height: '100%',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'space-between',
          background: '#FFFFFF',
          backgroundImage:
            'radial-gradient(80% 60% at 50% 0%, #E9F7F0 0%, #FFFFFF 70%)',
          padding: 80,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 16 }}>
          <div
            style={{
              width: 44,
              height: 44,
              borderRadius: 999,
              background: '#01AE66',
              display: 'flex',
            }}
          />
          <div style={{ fontSize: 34, fontWeight: 600, color: '#0A0F14' }}>Nelo</div>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column' }}>
          <div
            style={{
              fontSize: 82,
              fontWeight: 600,
              letterSpacing: '-0.03em',
              lineHeight: 1.05,
              color: '#0A0F14',
              display: 'flex',
              flexDirection: 'column',
            }}
          >
            <span>Choose your connections.</span>
            <span style={{ color: '#016B3F' }}>Keep your rewards.</span>
          </div>

          {/* No naira glyph here — ImageResponse has no font covering it and
              renders tofu. Keep this line to the Latin subset. */}
          <div style={{ fontSize: 30, color: '#4A5560', marginTop: 28, display: 'flex' }}>
            Rewarded for every connection that holds — never a price per phone number.
          </div>
        </div>
      </div>
    ),
    size,
  );
}
