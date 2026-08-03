'use client';

import { useActionState, useState, useTransition } from 'react';
import { CheckCircle2, TriangleAlert } from 'lucide-react';
import { toast } from 'sonner';

import { DataTable, TableBody, TableHeader, TableRow, Td, Th } from '@/components/data-table';
import { StatusBadge } from '@/components/status-badge';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { dateTime } from '@/lib/format';
import type { Admin } from '@/lib/types';

import {
  createAdmin,
  disableAdmin,
  enableAdmin,
  setAdminRole,
  type ActionResult,
} from '../actions';

const ROLES = [
  { value: 'support', label: 'Support', description: 'Views records and reviews content' },
  { value: 'finance', label: 'Finance', description: 'Also releases payouts' },
  { value: 'owner', label: 'Owner', description: 'Also manages rates, staff and erasure' },
];

export function StaffTable({ admins, currentId }: { admins: Admin[]; currentId: number }) {
  return (
    <DataTable>
      <TableHeader>
        <TableRow>
          <Th>Name</Th>
          <Th>Email</Th>
          <Th>Role</Th>
          <Th>Last signed in</Th>
          <Th align="right" />
        </TableRow>
      </TableHeader>
      <TableBody>
        {admins.map((admin) => (
          <StaffRow key={admin.id} admin={admin} isSelf={admin.id === currentId} />
        ))}
      </TableBody>
    </DataTable>
  );
}

function StaffRow({ admin, isSelf }: { admin: Admin; isSelf: boolean }) {
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  const disabled = Boolean(admin.disabled_at);

  return (
    <TableRow className={disabled ? 'opacity-60' : undefined}>
      <Td>
        {admin.name}
        {isSelf && <span className="ml-2 text-xs text-muted-foreground">You</span>}
      </Td>
      <Td className="text-muted-foreground">{admin.email}</Td>
      <Td>
        {/* Owners cannot change their own role — that is how an account list
            ends up with nobody able to administer it. */}
        {isSelf ? (
          <StatusBadge tone="info">{admin.role}</StatusBadge>
        ) : (
          <Select
            defaultValue={admin.role}
            disabled={pending}
            onValueChange={(value) =>
              startTransition(async () => {
                const result = await setAdminRole(admin.id, value);

                if (result?.error) {
                  setError(result.error);
                } else {
                  setError(null);
                  toast.success('Role updated');
                }
              })
            }
          >
            <SelectTrigger size="sm" className="w-32">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {ROLES.map((role) => (
                <SelectItem key={role.value} value={role.value}>
                  {role.label}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        )}
      </Td>
      <Td className="text-muted-foreground">{dateTime(admin.last_login_at)}</Td>
      <Td align="right">
        {isSelf ? (
          <span className="text-muted-foreground">—</span>
        ) : (
          <>
            <Button
              size="sm"
              variant={disabled ? 'outline' : 'destructive'}
              disabled={pending}
              onClick={() =>
                startTransition(async () => {
                  const result = disabled
                    ? await enableAdmin(admin.id)
                    : await disableAdmin(admin.id);

                  if (result?.error) {
                    setError(result.error);
                  } else {
                    setError(null);
                    toast.success(disabled ? 'Access restored' : 'Access removed');
                  }
                })
              }
            >
              {disabled ? 'Restore access' : 'Remove access'}
            </Button>
            {error && <p className="mt-1 text-xs text-destructive">{error}</p>}
          </>
        )}
      </Td>
    </TableRow>
  );
}

export function NewAdminForm() {
  const [state, formAction, pending] = useActionState<ActionResult, FormData>(createAdmin, {});
  const [open, setOpen] = useState(false);

  if (!open) {
    return (
      <Button variant="outline" onClick={() => setOpen(true)}>
        Add administrator
      </Button>
    );
  }

  return (
    <form action={formAction} className="space-y-4">
      <div className="grid gap-4 sm:grid-cols-2">
        <div className="space-y-2">
          <Label htmlFor="name">Name</Label>
          <Input id="name" name="name" required />
        </div>
        <div className="space-y-2">
          <Label htmlFor="email">Email</Label>
          <Input id="email" name="email" type="email" required />
        </div>
      </div>

      <div className="space-y-2">
        <Label htmlFor="role">Role</Label>
        <Select name="role" defaultValue="support">
          <SelectTrigger id="role" className="w-full">
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            {ROLES.map((role) => (
              <SelectItem key={role.value} value={role.value}>
                <span className="flex flex-col">
                  <span>{role.label}</span>
                  <span className="text-xs text-muted-foreground">{role.description}</span>
                </span>
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>

      <div className="space-y-2">
        <Label htmlFor="password">Password</Label>
        <Input id="password" name="password" type="password" minLength={12} required />
        <p className="text-xs text-muted-foreground">
          At least 12 characters. Share it separately and ask them to change it — you are choosing
          someone else&rsquo;s password here.
        </p>
      </div>

      {state.error && (
        <Alert variant="destructive">
          <TriangleAlert />
          <AlertDescription>{state.error}</AlertDescription>
        </Alert>
      )}

      {state.saved && (
        <Alert>
          <CheckCircle2 />
          <AlertDescription>Administrator added.</AlertDescription>
        </Alert>
      )}

      <div className="flex gap-2">
        <Button type="submit" disabled={pending}>
          {pending ? 'Adding…' : 'Add administrator'}
        </Button>
        <Button type="button" variant="ghost" onClick={() => setOpen(false)}>
          Cancel
        </Button>
      </div>
    </form>
  );
}
