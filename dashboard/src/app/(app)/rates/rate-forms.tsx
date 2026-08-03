'use client';

import { useActionState } from 'react';
import { CheckCircle2, Info, TriangleAlert } from 'lucide-react';

import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Separator } from '@/components/ui/separator';
import { Switch } from '@/components/ui/switch';
import { duration, naira } from '@/lib/format';
import type { PlatformRates, ViewRates } from '@/lib/types';

import { updatePlatformRates, updateViewRates, type ActionResult } from '../actions';

/** An amount, entered in kobo, with the naira equivalent shown underneath. */
function MoneyField({
  name,
  label,
  defaultValue,
  hint,
}: {
  name: string;
  label: string;
  defaultValue: number;
  hint?: string;
}) {
  return (
    <div className="space-y-2">
      <Label htmlFor={name}>{label}</Label>
      <Input
        id={name}
        name={name}
        type="number"
        min={0}
        defaultValue={defaultValue}
        className="tabular"
      />
      <p className="text-xs text-muted-foreground">
        {hint ? `${hint}. ` : ''}In kobo — currently {naira(defaultValue)}.
      </p>
    </div>
  );
}

function NumberField({
  name,
  label,
  defaultValue,
  hint,
  max,
}: {
  name: string;
  label: string;
  defaultValue: number;
  hint?: string;
  max?: number;
}) {
  return (
    <div className="space-y-2">
      <Label htmlFor={name}>{label}</Label>
      <Input
        id={name}
        name={name}
        type="number"
        min={0}
        max={max}
        defaultValue={defaultValue}
        className="tabular"
      />
      {hint && <p className="text-xs text-muted-foreground">{hint}</p>}
    </div>
  );
}

function Result({ state }: { state: ActionResult }) {
  if (state.error) {
    return (
      <Alert variant="destructive">
        <TriangleAlert />
        <AlertDescription>{state.error}</AlertDescription>
      </Alert>
    );
  }

  if (state.saved) {
    return (
      <Alert>
        <CheckCircle2 />
        <AlertDescription>Saved.</AlertDescription>
      </Alert>
    );
  }

  return null;
}

/** What a connection costs, and how the amount is split. */
export function PlatformRateForm({ rates, canEdit }: { rates: PlatformRates; canEdit: boolean }) {
  const [state, formAction, pending] = useActionState<ActionResult, FormData>(
    updatePlatformRates,
    {},
  );

  return (
    <form action={formAction} className="space-y-6">
      <Alert>
        <Info />
        <AlertDescription>
          Changes apply to the next connection. Rewards already opened keep the price they were
          opened at, so nothing a business has agreed to is altered.
        </AlertDescription>
      </Alert>

      <div className="grid gap-4 sm:grid-cols-3">
        <MoneyField name="sync_price_kobo" label="Business pays" defaultValue={rates.sync_price_kobo} />
        <MoneyField name="reward_kobo" label="Customer earns" defaultValue={rates.reward_kobo} />
        <MoneyField name="platform_fee_kobo" label="Nelo keeps" defaultValue={rates.platform_fee_kobo} />
      </div>

      <p className="text-xs text-muted-foreground">
        The three figures must balance: what the business pays equals what the customer earns plus
        what Nelo keeps. A mismatch is rejected on save.
      </p>

      <Separator />

      <div className="space-y-4">
        <Alert>
          <TriangleAlert />
          <AlertDescription>
            The clearance window is part of the agreed terms rather than a price. Changing how long
            a reward stays at risk changes what customers accepted, so update the legal version at
            the same time.
          </AlertDescription>
        </Alert>

        <div className="sm:max-w-xs">
          <NumberField
            name="clearance_days"
            label="Clearance window (days)"
            defaultValue={rates.clearance_days}
            max={90}
            hint="How long a connection must last before the reward clears."
          />
        </div>
      </div>

      <Separator />

      <div className="space-y-4">
        <h3 className="text-sm font-medium">Withdrawal limits</h3>
        <div className="grid gap-4 sm:grid-cols-2">
          <MoneyField
            name="withdrawal_min_kobo"
            label="Smallest withdrawal"
            defaultValue={rates.withdrawal_min_kobo}
          />
          <MoneyField
            name="withdrawal_max_kobo"
            label="Largest withdrawal"
            defaultValue={rates.withdrawal_max_kobo}
          />
          <MoneyField
            name="withdrawal_daily_max_kobo"
            label="Daily limit per customer"
            defaultValue={rates.withdrawal_daily_max_kobo}
          />
          <MoneyField
            name="auto_approve_below_kobo"
            label="Approve automatically below"
            defaultValue={rates.auto_approve_below_kobo}
            hint="Larger amounts wait in the payouts queue"
          />
        </div>
      </div>

      <p className="text-xs text-muted-foreground">
        The reward figure also appears on the marketing site and in the app, in{' '}
        {rates.published_in.map((path, index) => (
          <span key={path}>
            {index > 0 ? ' and ' : ''}
            <code className="font-mono">{path}</code>
          </span>
        ))}
        . Update those to match after changing it here.
      </p>

      <Result state={state} />

      {canEdit ? (
        <Button type="submit" disabled={pending}>
          {pending ? 'Saving…' : 'Save connection rates'}
        </Button>
      ) : (
        <p className="text-sm text-muted-foreground">Owner access required.</p>
      )}
    </form>
  );
}

/** What a qualified story view pays, and what counts as one. */
export function ViewRateForm({ rates, canEdit }: { rates: ViewRates; canEdit: boolean }) {
  const [state, formAction, pending] = useActionState<ActionResult, FormData>(updateViewRates, {});

  return (
    <form action={formAction} className="space-y-6">
      <div className="flex items-start justify-between gap-4 rounded-lg border p-4">
        <div className="space-y-1">
          <Label htmlFor="is_active">Pay for qualified story views</Label>
          <p className="text-xs text-muted-foreground">
            Off by default, so a deployment never starts paying on its own. While it is off, the app
            is told the reward is zero.
          </p>
        </div>
        <Switch id="is_active" name="is_active" defaultChecked={rates.is_active} />
      </div>

      <div className="grid gap-4 sm:grid-cols-3">
        <MoneyField name="reward_kobo" label="Viewer earns" defaultValue={rates.reward_kobo} />
        <MoneyField name="platform_fee_kobo" label="Nelo keeps" defaultValue={rates.platform_fee_kobo} />
        <div className="space-y-2">
          <Label>Business is charged</Label>
          <p className="tabular text-2xl font-semibold tracking-tight">{naira(rates.charge_kobo)}</p>
          <p className="text-xs text-muted-foreground">
            Always the sum of the two, so it cannot drift from them.
          </p>
        </div>
      </div>

      <Separator />

      <div className="space-y-4">
        <h3 className="text-sm font-medium">What counts as a view</h3>

        <div className="grid gap-4 sm:grid-cols-3">
          <NumberField
            name="qualify_percent"
            label="Share of the story (%)"
            defaultValue={rates.qualify_percent}
            max={100}
          />
          <NumberField
            name="qualify_floor_seconds"
            label="At least (seconds)"
            defaultValue={rates.qualify_floor_seconds}
            hint="Stops a quick scroll counting"
          />
          <NumberField
            name="qualify_ceiling_seconds"
            label="At most (seconds)"
            defaultValue={rates.qualify_ceiling_seconds}
            hint="Keeps long video workable"
          />
        </div>

        {/* Computed by the API, so these cannot disagree with the rule. */}
        <div className="rounded-lg border bg-muted/40 p-3">
          <p className="mb-1.5 text-xs font-medium">What that means today</p>
          <ul className="space-y-0.5 text-xs text-muted-foreground">
            {Object.entries(rates.examples).map(([length, required]) => (
              <li key={length} className="tabular">
                A {duration(Number(length))} story pays after {duration(required)}
              </li>
            ))}
          </ul>
        </div>
      </div>

      <Separator />

      <div className="grid gap-4 sm:grid-cols-2">
        <MoneyField
          name="daily_reward_cap_kobo"
          label="Daily limit per viewer"
          defaultValue={rates.daily_reward_cap_kobo}
          hint="Caps how much one person can earn from views in a day"
        />
        <NumberField
          name="clearance_days"
          label="Clearance window (days)"
          defaultValue={rates.clearance_days}
          max={90}
        />
      </div>

      <Result state={state} />

      {canEdit ? (
        <Button type="submit" disabled={pending}>
          {pending ? 'Saving…' : 'Save view rates'}
        </Button>
      ) : (
        <p className="text-sm text-muted-foreground">Owner access required.</p>
      )}
    </form>
  );
}
