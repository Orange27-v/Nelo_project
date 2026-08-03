/**
 * Turning what the API sends into what a person reads.
 *
 * Every amount arrives as an integer number of kobo. The division by 100
 * happens here and nowhere else — a second place that divides is a second
 * place that can forget to.
 */

/** ₦1,234.56 — mirrors `naira()` in website/src/lib/constants.ts. */
export function naira(kobo: number, options: { decimals?: boolean } = {}): string {
  const showDecimals = options.decimals ?? kobo % 100 !== 0;

  return `₦${(kobo / 100).toLocaleString('en-NG', {
    minimumFractionDigits: showDecimals ? 2 : 0,
    maximumFractionDigits: showDecimals ? 2 : 0,
  })}`;
}

/**
 * A negative balance rendered plainly.
 *
 * The settlement account is always negative — it carries the inverse of
 * everything the system holds, which is what makes the global sum zero. That
 * is correct, not an error, so it must not be styled as one.
 */
export function signedNaira(kobo: number): string {
  return kobo < 0 ? `−${naira(Math.abs(kobo))}` : naira(kobo);
}

export function number(value: number): string {
  return value.toLocaleString('en-NG');
}

/**
 * A delta as a percentage, or nothing at all.
 *
 * Null means the previous window was empty. There is no honest percentage for
 * growth from zero, so the caller renders a dash rather than "+100%".
 */
export function percent(delta: number | null): string | null {
  if (delta === null) return null;

  const sign = delta > 0 ? '+' : '';

  return `${sign}${(delta * 100).toFixed(delta === 0 ? 0 : 1)}%`;
}

export function date(iso: string | null | undefined): string {
  if (!iso) return '—';

  return new Date(iso).toLocaleDateString('en-NG', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  });
}

export function dateTime(iso: string | null | undefined): string {
  if (!iso) return '—';

  return new Date(iso).toLocaleString('en-NG', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

/** "3 days ago" — for queue rows, where age is the thing you are judging. */
export function relative(iso: string | null | undefined): string {
  if (!iso) return '—';

  const seconds = Math.round((Date.now() - new Date(iso).getTime()) / 1000);
  const units: [Intl.RelativeTimeFormatUnit, number][] = [
    ['year', 31_536_000],
    ['month', 2_592_000],
    ['day', 86_400],
    ['hour', 3_600],
    ['minute', 60],
  ];

  const formatter = new Intl.RelativeTimeFormat('en', { numeric: 'auto' });

  for (const [unit, size] of units) {
    if (Math.abs(seconds) >= size) {
      return formatter.format(-Math.round(seconds / size), unit);
    }
  }

  return 'just now';
}

/** Seconds as "5m 30s" — story watch requirements read badly in raw seconds. */
export function duration(seconds: number): string {
  if (seconds < 60) return `${seconds}s`;

  const minutes = Math.floor(seconds / 60);
  const rest = seconds % 60;

  return rest === 0 ? `${minutes}m` : `${minutes}m ${rest}s`;
}
