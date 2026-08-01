'use client';

import React, { useState, useEffect, useRef } from 'react';
import Image from 'next/image';
import Link from 'next/link';
import { Menu, X, ChevronDown } from 'lucide-react';
import { LinkButton } from '@/components/ui/Button';
import { NAV_ITEMS } from '@/lib/constants';

/**
 * Fixed navigation. Translucent over the page, gaining a hairline and a firmer
 * background once scrolled.
 *
 * The audience links sit in a dropdown built as a disclosure rather than a
 * menu widget: the contents are ordinary links, so native Tab order is the
 * right behaviour and arrow-key roving would only get in the way.
 */
export default function Navbar(): React.JSX.Element {
  const [isScrolled, setIsScrolled] = useState<boolean>(false);
  const [isMenuOpen, setIsMenuOpen] = useState<boolean>(false);
  const [openGroup, setOpenGroup] = useState<string | null>(null);
  const [mobileGroup, setMobileGroup] = useState<string | null>(null);

  const toggleRef = useRef<HTMLButtonElement | null>(null);
  const menuRef = useRef<HTMLDivElement | null>(null);
  const groupRef = useRef<HTMLDivElement | null>(null);
  const groupButtonRef = useRef<HTMLButtonElement | null>(null);

  useEffect(() => {
    const handleScroll = (): void => setIsScrolled(window.scrollY > 8);
    handleScroll();
    window.addEventListener('scroll', handleScroll, { passive: true });
    return () => window.removeEventListener('scroll', handleScroll);
  }, []);

  /* Close on Escape and return focus to the toggle that opened the menu. */
  useEffect(() => {
    if (!isMenuOpen) return;

    const handleKeyDown = (event: KeyboardEvent): void => {
      if (event.key !== 'Escape') return;
      setIsMenuOpen(false);
      toggleRef.current?.focus();
    };

    document.addEventListener('keydown', handleKeyDown);
    menuRef.current?.querySelector<HTMLElement>('a, button')?.focus();
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [isMenuOpen]);

  /* Dropdown: Escape closes and restores focus; a click or a Tab landing
     outside closes without stealing it. */
  useEffect(() => {
    if (openGroup === null) return;

    const handleKeyDown = (event: KeyboardEvent): void => {
      if (event.key !== 'Escape') return;
      setOpenGroup(null);
      groupButtonRef.current?.focus();
    };

    const closeIfOutside = (event: Event): void => {
      if (!groupRef.current?.contains(event.target as Node)) setOpenGroup(null);
    };

    document.addEventListener('keydown', handleKeyDown);
    document.addEventListener('pointerdown', closeIfOutside);
    document.addEventListener('focusin', closeIfOutside);
    return () => {
      document.removeEventListener('keydown', handleKeyDown);
      document.removeEventListener('pointerdown', closeIfOutside);
      document.removeEventListener('focusin', closeIfOutside);
    };
  }, [openGroup]);

  return (
    <header
      className={`fixed inset-x-0 top-0 z-50 transition-[color,background-color,border-color] duration-300 ${
        isScrolled || isMenuOpen
          ? 'bg-surface/80 backdrop-blur-xl border-b border-line'
          : 'bg-transparent border-b border-transparent'
      }`}
    >
      <div className="mx-auto w-full max-w-[var(--container-content)] px-6 sm:px-8">
        <div className="flex h-16 items-center justify-between">
          <Link href="/" className="flex items-center gap-2.5" aria-label="Nelo Marketplace, home">
            <Image src="/logo.svg" alt="" width={30} height={30} priority className="h-[30px] w-[30px]" />
            <span className="text-lg font-semibold tracking-tight text-ink">Nelo</span>
          </Link>

          <nav className="hidden md:flex items-center gap-9" aria-label="Main">
            {NAV_ITEMS.map((item) => {
              if (!item.children) {
                return (
                  <Link
                    key={item.href}
                    href={item.href as string}
                    className="text-caption font-medium text-ink-2 transition-[color,background-color,border-color] hover:text-ink"
                  >
                    {item.label}
                  </Link>
                );
              }

              const isOpen = openGroup === item.label;
              const panelId = `nav-group-${item.label.replace(/\W+/g, '-').toLowerCase()}`;

              return (
                <div
                  key={item.label}
                  ref={groupRef}
                  className="relative"
                  onMouseEnter={() => setOpenGroup(item.label)}
                  onMouseLeave={() => setOpenGroup(null)}
                >
                  <button
                    ref={groupButtonRef}
                    type="button"
                    aria-expanded={isOpen}
                    aria-controls={panelId}
                    onClick={() => setOpenGroup(isOpen ? null : item.label)}
                    className="flex items-center gap-1.5 text-caption font-medium text-ink-2 transition-[color,background-color,border-color] hover:text-ink"
                  >
                    {item.label}
                    <ChevronDown
                      aria-hidden="true"
                      className={`h-3.5 w-3.5 transition-transform duration-300 ease-out-expo ${
                        isOpen ? 'rotate-180' : ''
                      }`}
                    />
                  </button>

                  {/* Rendered always so the panel can fade rather than pop, and
                      hidden from tab order and screen readers when closed. */}
                  <div
                    id={panelId}
                    inert={!isOpen}
                    className={`absolute left-1/2 top-full w-60 -translate-x-1/2 pt-3 transition-[opacity,transform] duration-200 ease-out-expo ${
                      isOpen
                        ? 'pointer-events-auto translate-y-0 opacity-100'
                        : 'pointer-events-none -translate-y-1 opacity-0'
                    }`}
                  >
                    <div className="rounded-card border border-line bg-surface p-2 shadow-2">
                      {item.children.map((child) => (
                        <Link
                          key={child.href}
                          href={child.href}
                          onClick={() => setOpenGroup(null)}
                          className="block rounded-control px-3.5 py-2.5 text-caption font-medium text-ink-2 transition-[color,background-color,border-color] hover:bg-surface-2 hover:text-ink"
                        >
                          {child.label}
                        </Link>
                      ))}
                    </div>
                  </div>
                </div>
              );
            })}
          </nav>

          <div className="hidden md:block">
            <LinkButton href="/download" size="md">
              Get the app
            </LinkButton>
          </div>

          <button
            ref={toggleRef}
            type="button"
            onClick={() => setIsMenuOpen((open) => !open)}
            className="md:hidden -mr-2 rounded-control p-2 text-ink transition-[color,background-color,border-color] hover:bg-surface-2"
            aria-expanded={isMenuOpen}
            aria-controls="mobile-menu"
            aria-label={isMenuOpen ? 'Close menu' : 'Open menu'}
          >
            {isMenuOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>
      </div>

      {isMenuOpen && (
        <div
          id="mobile-menu"
          ref={menuRef}
          className="md:hidden border-t border-line bg-surface px-6 pb-7 pt-4"
        >
          {/* In the drawer the group is listed inline — a dropdown inside a
              drawer is a tap for no reason. */}
          <nav className="flex flex-col" aria-label="Main">
            {NAV_ITEMS.map((item) =>
              item.children ? (
                <div key={item.label} className="border-b border-line">
                  <button
                    type="button"
                    aria-expanded={mobileGroup === item.label}
                    aria-controls={`m-${item.label.replace(/\W+/g, '-').toLowerCase()}`}
                    onClick={() =>
                      setMobileGroup(mobileGroup === item.label ? null : item.label)
                    }
                    className="flex w-full items-center justify-between py-3.5 text-body font-medium text-ink"
                  >
                    {item.label}
                    <ChevronDown
                      aria-hidden="true"
                      className={`h-4 w-4 text-ink-3 transition-transform duration-300 ease-out-expo ${
                        mobileGroup === item.label ? 'rotate-180' : ''
                      }`}
                    />
                  </button>

                  {/* 0fr → 1fr animates to the content's natural height, which
                      a max-height guess cannot do without clipping or lag. */}
                  <div
                    id={`m-${item.label.replace(/\W+/g, '-').toLowerCase()}`}
                    inert={mobileGroup !== item.label}
                    className={`grid transition-[grid-template-rows,opacity] duration-300 ease-out-expo ${
                      mobileGroup === item.label
                        ? 'grid-rows-[1fr] opacity-100'
                        : 'grid-rows-[0fr] opacity-0'
                    }`}
                  >
                    <div className="overflow-hidden">
                      <div className="flex flex-col gap-1 pb-3.5 pl-3">
                        {item.children.map((child) => (
                          <Link
                            key={child.href}
                            href={child.href}
                            onClick={() => setIsMenuOpen(false)}
                            className="rounded-control py-2 text-caption font-medium text-ink-2"
                          >
                            {child.label}
                          </Link>
                        ))}
                      </div>
                    </div>
                  </div>
                </div>
              ) : (
                <Link
                  key={item.href}
                  href={item.href as string}
                  onClick={() => setIsMenuOpen(false)}
                  className="border-b border-line py-3.5 text-body font-medium text-ink"
                >
                  {item.label}
                </Link>
              ),
            )}
          </nav>

          <LinkButton
            href="/download"
            size="lg"
            className="mt-6 w-full"
            onClick={() => setIsMenuOpen(false)}
          >
            Get the app
          </LinkButton>
        </div>
      )}
    </header>
  );
}
