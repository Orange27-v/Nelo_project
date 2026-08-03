import type { Metadata } from 'next';
import { Info } from 'lucide-react';

import { PageHeader } from '@/components/page-header';
import { Alert, AlertDescription } from '@/components/ui/alert';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import * as api from '@/lib/api';
import { isOwner, requireAdmin } from '@/lib/dal';

import { PlatformRateForm, ViewRateForm } from './rate-forms';

export const metadata: Metadata = { title: 'Rates' };

export default async function RatesPage() {
  const session = await requireAdmin();
  const canEdit = isOwner(session.role);

  const [platform, views] = await Promise.all([api.platformRates(), api.viewRates()]);

  return (
    <>
      <PageHeader
        title="Rates"
        description="Two products with separate pricing: paid connections, and paid story views."
      />

      {!canEdit && (
        <Alert>
          <Info />
          <AlertDescription>
            You can view these rates. Changing them requires the owner role.
          </AlertDescription>
        </Alert>
      )}

      <Tabs defaultValue="connections">
        <TabsList>
          <TabsTrigger value="connections">Connections</TabsTrigger>
          <TabsTrigger value="views">Story views</TabsTrigger>
        </TabsList>

        <TabsContent value="connections" className="mt-4">
          <Card>
            <CardHeader>
              <CardTitle>Connection rates</CardTitle>
              <CardDescription>
                What a business pays for one mutual sync that lasts, and the withdrawal limits.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <PlatformRateForm rates={platform} canEdit={canEdit} />
            </CardContent>
          </Card>
        </TabsContent>

        <TabsContent value="views" className="mt-4">
          <Card>
            <CardHeader>
              <CardTitle>Story view rates</CardTitle>
              <CardDescription>
                What a qualified view of a funded story pays, and what qualifies as one.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <ViewRateForm rates={views} canEdit={canEdit} />
            </CardContent>
          </Card>
        </TabsContent>
      </Tabs>
    </>
  );
}
