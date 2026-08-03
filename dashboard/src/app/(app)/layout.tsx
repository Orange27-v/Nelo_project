import { AppSidebar } from '@/components/app-sidebar';
import { Separator } from '@/components/ui/separator';
import { SidebarInset, SidebarProvider, SidebarTrigger } from '@/components/ui/sidebar';
import { TooltipProvider } from '@/components/ui/tooltip';
import { UserMenu } from '@/components/user-menu';
import * as api from '@/lib/api';
import { requireAdmin } from '@/lib/dal';

/**
 * Every route in this group is rendered per request. A statically rendered
 * admin page would be built once and shared between administrators, before
 * there is anyone signed in to check.
 */
export const dynamic = 'force-dynamic';

export default async function AppLayout({ children }: { children: React.ReactNode }) {
  // Checked here before anything is fetched, and again in each action.
  const session = await requireAdmin();

  // Counts for the sidebar. These are a convenience, so a hiccup fetching them
  // should not take down the page.
  const queues = await api
    .metrics()
    .then((m) => m.queues)
    .catch(() => null);

  const admin = await api.me().catch(() => null);

  return (
    /*
     * The sidebar shows a tooltip for each item once it is collapsed to icons,
     * and those need a provider above them.
     */
    <TooltipProvider delayDuration={300}>
      <SidebarProvider>
        <AppSidebar
          role={session.role}
          name={admin?.name ?? 'Administrator'}
          email={admin?.email ?? ''}
          queues={{
            payouts: queues?.pending_payouts ?? 0,
            stories: queues?.pending_stories ?? 0,
            flags: queues?.open_flags ?? 0,
            dataRequests: queues?.pending_data_requests ?? 0,
          }}
        />

        <SidebarInset>
          <header className="flex h-14 shrink-0 items-center gap-2 border-b px-4">
            <SidebarTrigger className="-ml-1" />
            <Separator orientation="vertical" className="mr-2 h-4" />
            <span className="text-sm text-muted-foreground">Nelo administration</span>

            <div className="ml-auto">
              <UserMenu
                name={admin?.name ?? 'Administrator'}
                email={admin?.email ?? ''}
                role={session.role}
              />
            </div>
          </header>

          <div className="flex flex-1 flex-col gap-6 p-4 md:p-6">{children}</div>
        </SidebarInset>
      </SidebarProvider>
    </TooltipProvider>
  );
}
