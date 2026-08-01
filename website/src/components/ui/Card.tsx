import React from 'react';

interface CardProps {
  as?: 'div' | 'li' | 'article';
  tone?: 'surface' | 'muted' | 'dark';
  interactive?: boolean;
  className?: string;
  style?: React.CSSProperties;
  children: React.ReactNode;
}

const TONES = {
  surface: 'bg-surface border-line',
  muted: 'bg-surface-2 border-transparent',
  dark: 'bg-surface-3 border-line-dark text-white',
} as const;

/**
 * A card at the one radius and one elevation the system allows.
 * `interactive` adds the hover lift — only for cards that are themselves links
 * or buttons, never for static content.
 */
export default function Card({
  as: Tag = 'div',
  tone = 'surface',
  interactive = false,
  className = '',
  style,
  children,
}: CardProps): React.JSX.Element {
  return (
    <Tag
      style={style}
      className={[
        'rounded-card border p-7 sm:p-8 shadow-1',
        TONES[tone],
        interactive
          ? 'transition-[transform,box-shadow] duration-300 hover:-translate-y-1 hover:shadow-2'
          : '',
        className,
      ]
        .filter(Boolean)
        .join(' ')}
    >
      {children}
    </Tag>
  );
}
