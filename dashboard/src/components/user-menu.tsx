'use client';

import Link from 'next/link';
import { ChevronsUpDown, LogOut, ScrollText, ShieldCheck } from 'lucide-react';

import { Avatar, AvatarFallback } from '@/components/ui/avatar';
import { Button } from '@/components/ui/button';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuGroup,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import { SidebarMenuButton } from '@/components/ui/sidebar';
import { cn } from '@/lib/utils';
import type { AdminRole } from '@/lib/types';

import { logout } from '@/app/(app)/actions';

const ROLE_LABEL: Record<AdminRole, string> = {
  support: 'Support',
  finance: 'Finance',
  owner: 'Owner',
};

/** First letters of the first two words, so "Nelo Owner" reads as NO. */
function initials(name: string): string {
  return (
    name
      .split(/\s+/)
      .map((part) => part[0])
      .filter(Boolean)
      .slice(0, 2)
      .join('')
      .toUpperCase() || 'NA'
  );
}

export interface AccountProps {
  name: string;
  email: string;
  role: AdminRole;
}

export function UserAvatar({ name, className }: { name: string; className?: string }) {
  return (
    <Avatar className={cn('size-8', className)}>
      <AvatarFallback className="bg-primary text-primary-foreground text-xs font-medium">
        {initials(name)}
      </AvatarFallback>
    </Avatar>
  );
}

/**
 * The menu itself, shared by both triggers.
 *
 * The account menu appears in two places — the header and the foot of the
 * sidebar — so the items live here once. Two copies of this list would be two
 * places to add a link to and one of them would be forgotten.
 */
function AccountMenuItems({ name, email, role }: AccountProps) {
  return (
    <>
      <DropdownMenuLabel className="font-normal">
        <span className="block truncate font-medium">{name}</span>
        <span className="block truncate text-xs text-muted-foreground">{email}</span>
        <span className="mt-1 block text-xs text-muted-foreground">{ROLE_LABEL[role]}</span>
      </DropdownMenuLabel>

      <DropdownMenuSeparator />

      <DropdownMenuGroup>
        {/* Owner only — the route redirects anyone else straight back, so
            offering it to them would be offering a dead end. */}
        {role === 'owner' && (
          <DropdownMenuItem asChild>
            <Link href="/admins">
              <ShieldCheck />
              Administrators
            </Link>
          </DropdownMenuItem>
        )}

        <DropdownMenuItem asChild>
          <Link href="/activity">
            <ScrollText />
            Activity
          </Link>
        </DropdownMenuItem>
      </DropdownMenuGroup>

      <DropdownMenuSeparator />

      <DropdownMenuItem asChild variant="destructive">
        {/* A form rather than an onClick: signing out revokes the token on the
            server, so it is a submission, not a client-side state change. */}
        <form action={logout}>
          <button type="submit" className="flex w-full items-center gap-2">
            <LogOut />
            Sign out
          </button>
        </form>
      </DropdownMenuItem>
    </>
  );
}

/** The header trigger: an avatar on its own, at the top right. */
export function UserMenu(props: AccountProps) {
  return (
    <DropdownMenu>
      <DropdownMenuTrigger asChild>
        <Button
          variant="ghost"
          size="icon"
          className="size-8 rounded-full"
          aria-label={`Account menu for ${props.name}`}
        >
          <UserAvatar name={props.name} />
        </Button>
      </DropdownMenuTrigger>

      <DropdownMenuContent align="end" className="w-56">
        <AccountMenuItems {...props} />
      </DropdownMenuContent>
    </DropdownMenu>
  );
}

/**
 * The sidebar trigger: a full-width row at the foot of the rail.
 *
 * Collapses to just the avatar when the sidebar is in icon mode, which is why
 * the text is a sibling of the avatar rather than wrapped around it.
 */
export function SidebarUserMenu(props: AccountProps) {
  return (
    <DropdownMenu>
      <DropdownMenuTrigger asChild>
        <SidebarMenuButton size="lg" aria-label={`Account menu for ${props.name}`}>
          <UserAvatar name={props.name} className="rounded-md" />
          <div className="grid flex-1 text-left leading-tight">
            <span className="truncate font-medium">{props.name}</span>
            <span className="truncate text-xs text-muted-foreground">{ROLE_LABEL[props.role]}</span>
          </div>
          <ChevronsUpDown className="ml-auto size-4" />
        </SidebarMenuButton>
      </DropdownMenuTrigger>

      <DropdownMenuContent side="top" align="start" className="w-56">
        <AccountMenuItems {...props} />
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
