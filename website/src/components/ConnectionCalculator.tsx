'use client';

import React, { useId, useState } from 'react';
import {
  REWARD_AMOUNT,
  CLEARANCE_DAYS,
  BUSINESS_PLATFORM_FEE,
  BUSINESS_COST_PER_CONNECTION,
  naira,
} from '@/lib/constants';

type Side = 'customer' | 'business';

/**
 * Connection calculator.
 *
 * The version this replaces multiplied daily syncs by 365 to project a yearly
 * figure, which R5 ("one reward per business, ever") makes impossible — 15 a
 * day for a year would need 5,475 distinct businesses. The unit here is
 * therefore businesses connected, not connections per day, and the second
 * slider makes the forfeit path (R2) visible rather than assuming every
 * connection holds.
 */
export default function ConnectionCalculator(): React.JSX.Element {
  const [side, setSide] = useState<Side>('customer');
  const [businesses, setBusinesses] = useState<number>(40);
  const [holdRate, setHoldRate] = useState<number>(80);
  const [connections, setConnections] = useState<number>(250);

  const businessesId = useId();
  const holdRateId = useId();
  const connectionsId = useId();

  const held = Math.round((businesses * holdRate) / 100);
  const lapsed = businesses - held;
  const cleared = held * REWARD_AMOUNT;
  const forfeited = lapsed * REWARD_AMOUNT;

  const campaignCost = connections * BUSINESS_COST_PER_CONNECTION;
  const toCustomers = connections * REWARD_AMOUNT;
  const toPlatform = connections * BUSINESS_PLATFORM_FEE;

  return (
    <div className="mt-14 overflow-hidden rounded-panel border border-line bg-surface shadow-1">
      {/* Side switcher */}
      <div className="flex border-b border-line" role="tablist" aria-label="Calculator side">
        {(['customer', 'business'] as const).map((value) => (
          <button
            key={value}
            type="button"
            role="tab"
            id={`calc-tab-${value}`}
            aria-selected={side === value}
            aria-controls={`calc-panel-${value}`}
            onClick={() => setSide(value)}
            className={`flex-1 px-5 py-4 text-caption font-semibold transition-[color,background-color,border-color] ${
              side === value
                ? 'bg-surface-2 text-ink'
                : 'text-ink-3 hover:text-ink'
            }`}
          >
            {value === 'customer' ? "What you'd earn" : 'What a business pays'}
          </button>
        ))}
      </div>

      {side === 'customer' ? (
        <div
          role="tabpanel"
          id="calc-panel-customer"
          aria-labelledby="calc-tab-customer"
          className="p-7 sm:p-10"
        >
          <div className="space-y-9">
            <div>
              <div className="flex flex-wrap items-baseline justify-between gap-2">
                <label htmlFor={businessesId} className="text-caption font-semibold text-ink">
                  Businesses you connect with
                </label>
                <span className="text-h3 tabular-nums text-ink">{businesses}</span>
              </div>
              <input
                id={businessesId}
                type="range"
                min={1}
                max={200}
                value={businesses}
                onChange={(event) => setBusinesses(Number(event.target.value))}
                aria-valuetext={`${businesses} businesses`}
                className="mt-4"
              />
            </div>

            <div>
              <div className="flex flex-wrap items-baseline justify-between gap-2">
                <label htmlFor={holdRateId} className="text-caption font-semibold text-ink">
                  Connections you keep past {CLEARANCE_DAYS} days
                </label>
                <span className="text-h3 tabular-nums text-ink">{holdRate}%</span>
              </div>
              <input
                id={holdRateId}
                type="range"
                min={0}
                max={100}
                step={5}
                value={holdRate}
                onChange={(event) => setHoldRate(Number(event.target.value))}
                aria-valuetext={`${holdRate} percent of connections held`}
                className="mt-4"
              />
            </div>
          </div>

          <div className="mt-10 grid gap-4 sm:grid-cols-2">
            <div className="rounded-card bg-brand-tint p-6">
              <p className="text-eyebrow uppercase text-brand-ink">Cleared</p>
              <p className="mt-2 text-h2 tabular-nums text-brand-ink">{naira(cleared)}</p>
              <p className="mt-1 text-caption text-ink-2">
                {held} {held === 1 ? 'connection' : 'connections'} held. Yours to withdraw.
              </p>
            </div>

            <div className="rounded-card bg-surface-2 p-6">
              <p className="text-eyebrow uppercase text-ink-3">Forfeited</p>
              <p className="mt-2 text-h2 tabular-nums text-ink-2">{naira(forfeited)}</p>
              <p className="mt-1 text-caption text-ink-2">
                {lapsed} {lapsed === 1 ? 'connection' : 'connections'} broken inside the window.
              </p>
            </div>
          </div>

          <p className="mt-7 max-w-[64ch] text-caption text-ink-3">
            Each business rewards you once, across all time. Rewards clear after{' '}
            {CLEARANCE_DAYS} days if the connection holds — break it yourself before then and it
            is forfeited, not delayed. An illustration, not a forecast.
          </p>
        </div>
      ) : (
        <div
          role="tabpanel"
          id="calc-panel-business"
          aria-labelledby="calc-tab-business"
          className="p-7 sm:p-10"
        >
          <div>
            <div className="flex flex-wrap items-baseline justify-between gap-2">
              <label htmlFor={connectionsId} className="text-caption font-semibold text-ink">
                Customer connections
              </label>
              <span className="text-h3 tabular-nums text-ink">
                {connections.toLocaleString('en-NG')}
              </span>
            </div>
            <input
              id={connectionsId}
              type="range"
              min={50}
              max={5000}
              step={50}
              value={connections}
              onChange={(event) => setConnections(Number(event.target.value))}
              aria-valuetext={`${connections} connections, ${naira(campaignCost)}`}
              className="mt-4"
            />
          </div>

          <div className="mt-10 rounded-card bg-surface-2 p-6 sm:p-8">
            <p className="text-eyebrow uppercase text-ink-3">Total</p>
            <p className="mt-2 text-h2 tabular-nums text-ink">{naira(campaignCost)}</p>

            <dl className="mt-7 space-y-3 border-t border-line pt-6">
              <div className="flex items-baseline justify-between gap-4">
                <dt className="text-caption text-ink-2">
                  To customers ({naira(REWARD_AMOUNT)} each)
                </dt>
                <dd className="text-caption font-semibold tabular-nums text-ink">
                  {naira(toCustomers)}
                </dd>
              </div>
              <div className="flex items-baseline justify-between gap-4">
                <dt className="text-caption text-ink-2">
                  Platform fee ({naira(BUSINESS_PLATFORM_FEE)} per connection)
                </dt>
                <dd className="text-caption font-semibold tabular-nums text-ink">
                  {naira(toPlatform)}
                </dd>
              </div>
            </dl>
          </div>

          <p className="mt-7 max-w-[64ch] text-caption text-ink-3">
            {naira(BUSINESS_COST_PER_CONNECTION)} per connection, with no subscription. You are
            paying for a consented relationship, so a connection the customer never holds is not a
            connection you keep paying for.
          </p>
        </div>
      )}
    </div>
  );
}
