import type { Metadata } from 'next';

import { PageHeader } from '@/components/page-header';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';
import * as api from '@/lib/api';
import { requireOwner } from '@/lib/dal';

import { NewAdminForm, StaffTable } from './staff-table';

export const metadata: Metadata = { title: 'Administrators' };

export default async function AdminsPage() {
  // Owner only, checked here and again in the API.
  const session = await requireOwner();

  const admins = await api.admins();

  return (
    <>
      <PageHeader
        title="Administrators"
        description="Removing access keeps the account and its history. Deleting the record would lose what they did while they had it."
      />

      <Card className="gap-0 py-0 overflow-hidden">
        <CardHeader className="py-4">
          <CardTitle>Who has access</CardTitle>
        </CardHeader>
        <CardContent className="px-0">
          <StaffTable admins={admins} currentId={session.adminId} />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>Add someone</CardTitle>
          <CardDescription>
            They sign in with an email and password, separate from any marketplace account.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <NewAdminForm />
        </CardContent>
      </Card>
    </>
  );
}
