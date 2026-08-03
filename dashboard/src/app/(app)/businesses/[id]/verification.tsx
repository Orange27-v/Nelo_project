'use client';

import { useState, useTransition } from 'react';
import { toast } from 'sonner';

import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';

import { setVerification } from '../../actions';

const TIERS = [
  { value: 'none', label: 'None' },
  { value: 'verified', label: 'Verified' },
  { value: 'gold', label: 'Gold' },
  { value: 'pro', label: 'Pro' },
  { value: 'enterprise', label: 'Enterprise' },
];

export function VerificationControl({ id, tier }: { id: number; tier: string }) {
  const [value, setValue] = useState(tier);
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  return (
    <div className="space-y-3">
      <div className="space-y-2">
        <Label htmlFor="tier">Tier</Label>
        <Select value={value} onValueChange={setValue}>
          <SelectTrigger id="tier" className="w-full">
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            {TIERS.map((option) => (
              <SelectItem key={option.value} value={option.value}>
                {option.label}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>

      <p className="text-sm text-muted-foreground">
        A tier raises this business in Discover and in the story feed, so it is set here rather than
        by the business.
      </p>

      {error && <p className="text-sm text-destructive">{error}</p>}

      <Button
        variant="outline"
        disabled={pending || value === tier}
        onClick={() =>
          startTransition(async () => {
            const result = await setVerification(id, value);

            if (result?.error) {
              setError(result.error);
            } else {
              setError(null);
              toast.success('Tier updated');
            }
          })
        }
      >
        {pending ? 'Saving…' : 'Save'}
      </Button>
    </div>
  );
}
