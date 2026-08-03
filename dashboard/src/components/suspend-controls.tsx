'use client';

import { useState, useTransition } from 'react';
import { toast } from 'sonner';

import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';

/**
 * Suspend or restore an account. The reason is required by the API as well —
 * this only makes it the first thing on screen, since it is what gets asked
 * about afterwards.
 */
export function SuspendControls({
  suspendedAt,
  suspensionReason,
  noun,
  onSuspend,
  onRestore,
}: {
  suspendedAt: string | null;
  suspensionReason: string | null;
  noun: string;
  onSuspend: (formData: FormData) => Promise<{ error?: string }>;
  onRestore: () => Promise<{ error?: string }>;
}) {
  const [open, setOpen] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  if (suspendedAt) {
    return (
      <div className="space-y-3">
        <Alert variant="destructive">
          <AlertDescription>
            {suspensionReason ?? `This ${noun} is suspended.`}
          </AlertDescription>
        </Alert>

        <p className="text-sm text-muted-foreground">
          They cannot sign in and are not visible to others. Balances and rewards already earned are
          unchanged — suspending removes access only.
        </p>

        <Button
          variant="outline"
          disabled={pending}
          onClick={() =>
            startTransition(async () => {
              const result = await onRestore();

              if (result?.error) {
                setError(result.error);
              } else {
                setError(null);
                toast.success('Suspension lifted');
              }
            })
          }
        >
          {pending ? 'Restoring…' : 'Lift suspension'}
        </Button>

        {error && <p className="text-sm text-destructive">{error}</p>}
      </div>
    );
  }

  if (!open) {
    return (
      <div className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Suspending removes access straight away and signs them out. It does not change their
          balance or any reward already earned.
        </p>
        <Button variant="destructive" onClick={() => setOpen(true)}>
          Suspend {noun}
        </Button>
      </div>
    );
  }

  return (
    <form
      className="space-y-3"
      action={(formData) =>
        startTransition(async () => {
          const result = await onSuspend(formData);

          if (result?.error) {
            setError(result.error);
          } else {
            setError(null);
            setOpen(false);
            toast.success(`${noun[0].toUpperCase()}${noun.slice(1)} suspended`);
          }
        })
      }
    >
      <div className="space-y-2">
        <Label htmlFor="reason">Reason</Label>
        <Textarea
          id="reason"
          name="reason"
          rows={3}
          required
          autoFocus
          placeholder="Recorded against the account and shown in the activity log."
        />
      </div>

      {error && <p className="text-sm text-destructive">{error}</p>}

      <div className="flex gap-2">
        <Button type="submit" variant="destructive" disabled={pending}>
          {pending ? 'Suspending…' : 'Confirm'}
        </Button>
        <Button type="button" variant="ghost" onClick={() => setOpen(false)} disabled={pending}>
          Cancel
        </Button>
      </div>
    </form>
  );
}
