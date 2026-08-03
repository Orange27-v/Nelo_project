'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import {
  Banknote,
  Building2,
  Flag,
  Images,
  LayoutDashboard,
  ScrollText,
  Settings2,
  ShieldCheck,
  Users,
} from 'lucide-react';

import { Logo } from '@/components/logo';
import { SidebarUserMenu } from '@/components/user-menu';
import { cn } from '@/lib/utils';
import {
  Sidebar,
  SidebarContent,
  SidebarFooter,
  SidebarGroup,
  SidebarGroupContent,
  SidebarGroupLabel,
  SidebarHeader,
  SidebarMenu,
  SidebarMenuBadge,
  SidebarMenuButton,
  SidebarMenuItem,
  SidebarRail,
} from '@/components/ui/sidebar';
import type { AdminRole } from '@/lib/types';


interface Item {
  href: string;
  label: string;
  icon: React.ComponentType<{ className?: string }>;
  badge?: number;
  /** Roles allowed to see it. Absent means everyone. */
  roles?: AdminRole[];
}

export function AppSidebar({
  role,
  name,
  email,
  queues,
}: {
  role: AdminRole;
  name: string;
  email: string;
  queues: { payouts: number; stories: number; flags: number; dataRequests: number };
}) {
  const pathname = usePathname();

  const groups: { heading: string; items: Item[] }[] = [
    {
      heading: 'General',
      items: [{ href: '/', label: 'Dashboard', icon: LayoutDashboard }],
    },
    {
      heading: 'Accounts',
      items: [
        { href: '/users', label: 'Customers', icon: Users },
        { href: '/businesses', label: 'Businesses', icon: Building2 },
      ],
    },
    {
      heading: 'Review',
      items: [
        { href: '/payouts', label: 'Payouts', icon: Banknote, badge: queues.payouts },
        { href: '/stories', label: 'Stories', icon: Images, badge: queues.stories },
        { href: '/flags', label: 'Disputes', icon: Flag, badge: queues.flags },
        {
          href: '/data-requests',
          label: 'Data requests',
          icon: ScrollText,
          badge: queues.dataRequests,
        },
      ],
    },
    {
      heading: 'Configuration',
      items: [
        { href: '/rates', label: 'Rates', icon: Settings2 },
        { href: '/admins', label: 'Administrators', icon: ShieldCheck, roles: ['owner'] },
        { href: '/activity', label: 'Activity', icon: ScrollText },
      ],
    },
  ];

  return (
    <Sidebar collapsible="icon">
      <SidebarHeader className="border-b">
        <SidebarMenu>
          <SidebarMenuItem>
            <SidebarMenuButton size="lg" asChild className="hover:bg-transparent">
              <Link href="/">
                <div className="flex aspect-square size-8 shrink-0 items-center justify-center">
                  <Logo size={28} />
                </div>
                <div className="grid flex-1 text-left leading-tight">
                  <span className="truncate font-semibold">Nelo</span>
                  <span className="truncate text-xs text-muted-foreground">Admin console</span>
                </div>
              </Link>
            </SidebarMenuButton>
          </SidebarMenuItem>
        </SidebarMenu>
      </SidebarHeader>

      <SidebarContent>
        {groups.map((group) => {
          const visible = group.items.filter((item) => !item.roles || item.roles.includes(role));

          if (visible.length === 0) return null;

          return (
            <SidebarGroup key={group.heading}>
              <SidebarGroupLabel className="px-2 text-[0.6875rem] font-semibold uppercase tracking-wider text-muted-foreground/80">
                {group.heading}
              </SidebarGroupLabel>
              <SidebarGroupContent>
                <SidebarMenu className="gap-0.5">
                  {visible.map((item) => {
                    // Exact match at the root, prefix elsewhere, so /users/12
                    // still highlights Customers.
                    const active =
                      item.href === '/' ? pathname === '/' : pathname.startsWith(item.href);

                    return (
                      <SidebarMenuItem key={item.href}>
                        <SidebarMenuButton
                          asChild
                          isActive={active}
                          tooltip={item.label}
                          className={cn(
                            'relative h-9 gap-2.5 px-2.5',
                            // Icons sit back until the row is hovered or
                            // current, so the labels lead and the rail reads
                            // as a list rather than a row of symbols.
                            '[&_svg]:text-muted-foreground [&_svg]:transition-colors',
                            'hover:[&_svg]:text-sidebar-accent-foreground',
                            active && [
                              'font-medium',
                              '[&_svg]:text-sidebar-primary',
                              // A rule down the left edge. The tinted
                              // background alone is easy to miss against a
                              // white rail, and this survives being scanned
                              // quickly.
                              'before:absolute before:inset-y-1.5 before:left-0 before:w-0.5',
                              'before:rounded-full before:bg-sidebar-primary',
                              'group-data-[collapsible=icon]:before:hidden',
                            ],
                          )}
                        >
                          <Link href={item.href}>
                            <item.icon />
                            <span>{item.label}</span>
                          </Link>
                        </SidebarMenuButton>

                        {/* Only rendered when there is something waiting, so
                            an empty queue shows nothing rather than a zero. */}
                        {item.badge ? (
                          <SidebarMenuBadge
                            className={cn(
                              'top-2 h-5 min-w-5 rounded-full px-1.5 text-[0.6875rem] font-semibold tabular',
                              'bg-sidebar-primary/12 text-sidebar-primary',
                              'peer-hover/menu-button:text-sidebar-primary',
                              'peer-data-active/menu-button:bg-sidebar-primary peer-data-active/menu-button:text-sidebar-primary-foreground',
                            )}
                          >
                            {item.badge}
                          </SidebarMenuBadge>
                        ) : null}
                      </SidebarMenuItem>
                    );
                  })}
                </SidebarMenu>
              </SidebarGroupContent>
            </SidebarGroup>
          );
        })}
      </SidebarContent>

      <SidebarFooter className="border-t">
        <SidebarMenu>
          <SidebarMenuItem>
            <SidebarUserMenu name={name} email={email} role={role} />
          </SidebarMenuItem>
        </SidebarMenu>
      </SidebarFooter>

      <SidebarRail />
    </Sidebar>
  );
}
