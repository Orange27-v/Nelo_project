# Relationship Rules

The rules that govern how a connection is formed, held, broken, and paid for.

This is the source of truth for the reward mechanic. The Flutter blocs
implement it today; the backend must implement the same rules, because the
client cannot be trusted to enforce money.

---

## 1. The position

**Businesses pay to build permission-based relationships.** Users grant
permission to connect with businesses *they choose*, and are rewarded for
verified participation.

Not: "get paid for sharing contacts."

This is not a wording preference. It sets what the product is allowed to do:

- A user never sells a contact. They grant a revocable permission.
- The reward is for **participation that lasts**, never a price per phone
  number.
- What a business buys is a *consented relationship*, and the evidence it
  worked is retention — not a count of paid sign-ups.

Every rule below exists to make that literally true in the mechanics, not just
in the copy. If a rule and the copy ever disagree, the rule wins and the copy
is wrong.

---

## 2. The core rule

> A reward is earned by a connection that **holds**, not by a contact that is
> handed over.

Concretely: confirming a sync credits **nothing**. It opens a clearance
window. The reward is earned only if the window closes with the connection
still standing.

`kEarningsClearanceDays` is a **condition, not a payment delay.**
(`lib/config/constants.dart`)

| Constant | Value | Meaning |
|---|---|---|
| `kSyncRewardAmount` | ₦25 | Reward for one connection that holds |
| `kEarningsClearanceDays` | 5 | Days a connection must survive |

A reward is always in exactly one state: `pending → cleared | forfeited`
(`RewardStatus`, `lib/models/pending_reward.dart`).

---

## 3. The rules

### R1 — A confirmed sync credits nothing

`SyncConfirmed` opens a `PendingReward` and adds no money. Pending rewards are
never withdrawable.

*Why:* the moment saving a contact produces money, the product is buying
contacts. This is the rule the whole position rests on.

*Enforced:* `WalletBloc._onSyncConfirmed`; withdrawal limits re-check
`availableBalance` only.

### R2 — Breaking the connection forfeits the reward

If the customer unsyncs, blocks, or the contact fails verification inside the
window, the reward is forfeited — not postponed.

*Why:* without a forfeit path the window is just a five-day delay, and the
reward is a piece rate again.

*Enforced:* `ConnectionBroken` → `ConnectionBreak.customerUnsynced`,
`.customerBlocked`, `.verificationFailed`.

### R3 — A business dropping the customer still pays out

`ConnectionBreak.businessRemoved` does **not** forfeit. Only breaks the
*customer* controls cost them the reward.

*Why:* otherwise a business takes the connection, drops it on day 4, and keeps
its money. That would turn the mechanic into a way to acquire contacts free.

*Enforced:* `ConnectionBreakRules.forfeitsReward`.

### R4 — Cleared money is never clawed back

Once a reward clears, it is the customer's — even if they unsync the next day.
There is no retroactive debit, ever.

*Why:* retroactive debits destroy trust faster than anything else we could do.
The clearance window is the **only** enforcement point.

*Enforced:* `WalletBloc._onConnectionBroken` touches pending rewards only.

### R5 — One reward per business, ever

A customer earns at most one reward from any given business, across all time —
including after a forfeit.

*Why:* without it, sync → unsync → re-sync farms the same business
indefinitely, which is exactly what the window exists to stop.

*Enforced:* `WalletBloc._onSyncConfirmed` rejects a business already present
in `rewards`.

### R6 — The cost is stated before the tap, not after

Any action that would forfeit a pending reward must name the amount being
given up, in the confirmation, before it happens.

*Why:* the rule only reads as fair if it is visible in advance. Discovering it
afterwards in the wallet is the kind of surprise this whole design avoids.

*Enforced:* unsync confirmation in
`lib/screens/user/syncs_screen/syncs_screen.dart`.

### R7 — Only the customer side earns

A business syncing from its own dashboard is the paying side and opens no
reward. `ContactSyncModal.show` requires an explicit `opensReward:` at every
call site — there is no default.

*Why:* both sides share one modal. Either default would eventually pay the
wrong person, silently.

### R8 — Pending balance is derived, never stored

`WalletState.pendingBalance` is summed from pending rewards.

*Why:* the balance card, the withdraw screen and the ledger cannot then drift
apart, and there is no second number to keep in sync.

### R9 — The sweep must run on resume

Rewards mature against the wall clock, so a window can close while the app is
backgrounded. `ClearanceChecked` fires at launch and on every resume.

*Why:* without it a customer opens the wallet to money that should already be
theirs.

*Enforced:* `_AppRouterState.didChangeAppLifecycleState`, `lib/app.dart`.

---

## 4. Known weak spot: business identity

R5 is only as strong as the key it uses. The sync screens pass untyped maps
and most carry no `id`, so `businessIdFrom()` falls back to the **display
name** — which two businesses can share.

Until the backend supplies stable ids, "one reward per business, ever" is
softer than it sounds. It is isolated to one function
(`lib/models/pending_reward.dart`) so the swap is a one-line change.

---

## 5. Open questions

1. **When is the business charged?** `doc.md` has a business paying ₦36 per
   sync (₦25 customer + ₦11 platform). If it is charged at sync confirmation
   but the reward can be forfeited, who keeps the ₦25 on a forfeit? Charging
   at *clearance* keeps the position coherent — the business pays for a
   relationship that held — but it delays revenue.

   **Provisionally answered in the handbook, Section 4.10:** on a forfeit no
   reward is payable and the business is not charged the customer's share.
   The terms could not stay silent on it. This is a commercial decision that
   still needs confirming, and it says nothing yet about the ₦11 platform
   fee — whether Nelo keeps that on a forfeited connection is undecided.
2. **How is a broken connection detected?** Today only an explicit in-app
   unsync raises `ConnectionBroken`. Deleting the contact outside the app, or
   blocking on WhatsApp, is invisible to us. `verificationFailed` exists for
   this and has no producer yet.
3. **WhatsApp platform risk.** Verify the current WhatsApp Business messaging
   policy on acquiring phone numbers before the economics harden. A
   per-contact transfer price is the pattern those policies target; a reward
   for a held relationship is a different shape, but this needs checking
   against the real terms rather than assumed.

---

## 6. Coverage

### Tests

- `test/logic/reward_clearance_test.dart` — R1–R5, R8
- `test/widget/sync_opens_reward_test.dart` — R1, R7, and business identity

Not yet covered: R6 and R9 have no tests.

### Legal handbook

`term_policies_conditions.md` v1.1 states R1–R6. The load-bearing clause is
**5.6 Retention of the Mutual Sync**, supported by definitions 1.16–1.18
(Unsync, Retention, Forfeiture) and by 3.8, 4.10 and 7.4 for the customer,
business and fraud framings respectively.

Any change to R1–R6 is a change to the terms people have accepted. Bump
`kLegalVersion` and the handbook version together, or consent records will
point at text that no longer says what was agreed.
