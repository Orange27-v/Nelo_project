'use client';

import { useState, useTransition } from 'react';
import { toast } from 'sonner';

import { Button } from '@/components/ui/button';
import { Textarea } from '@/components/ui/textarea';
import type { ActionResult } from '@/app/(app)/actions';

/**
 * Approve, or decline with a note. Used by the payout, story and dispute
 * queues. The note is required by each decline endpoint, since it is passed on
 * to the person affected.
 */
export function ReviewActions({
  approveLabel = 'Approve',
  rejectLabel = 'Decline',
  rejectPrompt,
  rejectField,
  canAct = true,
  deniedReason,
  onApprove,
  onReject,
}: {
  approveLabel?: string;
  rejectLabel?: string;
  rejectPrompt: string;
  rejectField: 'reason' | 'note';
  canAct?: boolean;
  deniedReason?: string;
  onApprove: () => Promise<ActionResult>;
  onReject: (formData: FormData) => Promise<ActionResult>;
}) {
  const [rejecting, setRejecting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  if (!canAct) {
    // Not offered rather than shown disabled — the API would refuse it.
    return <span className="text-xs text-muted-foreground">{deniedReason}</span>;
  }

  if (rejecting) {
    return (
      <form
        className="min-w-64 space-y-2"
        action={(formData) =>
          startTransition(async () => {
            const result = await onReject(formData);

            if (result?.error) {
              setError(result.error);
            } else {
              setError(null);
              setRejecting(false);
              toast.success(`${rejectLabel}d`);
            }
          })
        }
      >
        <Textarea name={rejectField} rows={2} required autoFocus placeholder={rejectPrompt} />

        {error && <p className="text-sm text-destructive">{error}</p>}

        <div className="flex gap-2">
          <Button type="submit" size="sm" variant="destructive" disabled={pending}>
            {pending ? 'Sending…' : 'Confirm'}
          </Button>
          <Button
            type="button"
            size="sm"
            variant="ghost"
            onClick={() => setRejecting(false)}
            disabled={pending}
          >
            Cancel
          </Button>
        </div>
      </form>
    );
  }

  return (
    <div className="space-y-1">
      <div className="flex justify-end gap-2">
        <Button
          size="sm"
          disabled={pending}
          onClick={() =>
            startTransition(async () => {
              const result = await onApprove();

              if (result?.error) {
                setError(result.error);
              } else {
                setError(null);
                toast.success(`${approveLabel}d`);
              }
            })
          }
        >
          {pending ? 'Working…' : approveLabel}
        </Button>
        <Button size="sm" variant="outline" onClick={() => setRejecting(true)} disabled={pending}>
          {rejectLabel}
        </Button>
      </div>

      {error && <p className="text-sm text-destructive">{error}</p>}
    </div>
  );
}
