'use client';

import { useState, useTransition } from 'react';
import { toast } from 'sonner';

import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';

import { eraseUser } from '../../actions';

/**
 * Handles an erasure request.
 *
 * The wording matters: this scrubs the profile rather than deleting the row,
 * because financial records have to be retained. Someone who believes they
 * have deleted an account and later finds ledger entries has been misled by
 * the button, not by the law.
 */
export function EraseUser({ id, alreadyAnonymised }: { id: number; alreadyAnonymised: boolean }) {
  const [confirmation, setConfirmation] = useState('');
  const [open, setOpen] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  if (alreadyAnonymised) {
    return <p className="text-sm text-muted-foreground">This account has already been anonymised.</p>;
  }

  return (
    <div className="space-y-3">
      <p className="text-sm text-muted-foreground">
        Anonymises the customer: name, phone and profile details are removed. Ledger entries remain,
        because financial records must be kept.
      </p>

      {!open ? (
        <Button variant="outline" onClick={() => setOpen(true)}>
          Anonymise account
        </Button>
      ) : (
        <>
          <Alert variant="destructive">
            <AlertDescription>This cannot be undone.</AlertDescription>
          </Alert>

          <div className="space-y-2">
            <Label htmlFor="confirm">
              Type <span className="font-mono">ERASE</span> to confirm
            </Label>
            <Input
              id="confirm"
              value={confirmation}
              onChange={(event) => setConfirmation(event.target.value)}
              autoFocus
            />
          </div>

          {error && <p className="text-sm text-destructive">{error}</p>}

          <div className="flex gap-2">
            <Button
              variant="destructive"
              disabled={confirmation !== 'ERASE' || pending}
              onClick={() =>
                startTransition(async () => {
                  const result = await eraseUser(id);

                  if (result?.error) {
                    setError(result.error);
                  } else {
                    setError(null);
                    setOpen(false);
                    toast.success('Account anonymised');
                  }
                })
              }
            >
              {pending ? 'Working…' : 'Anonymise'}
            </Button>
            <Button variant="ghost" onClick={() => setOpen(false)} disabled={pending}>
              Cancel
            </Button>
          </div>
        </>
      )}
    </div>
  );
}
