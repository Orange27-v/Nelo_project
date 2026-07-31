# End-to-end runs

Two scripts that drive the real HTTP API against a real database, using the
same endpoints and payload shapes the Flutter repositories send.

They are deliberately not part of `pest`. The Pest suite runs on SQLite in
memory and proves the rules; these prove the *wiring* — that MariaDB, the
queue, the ledger and the routes all agree once they are actually talking to
each other. Several real problems only showed up here: a MySQL index name over
the 64-character limit, and a phone validator that (correctly) rejected test
data nobody had checked against the prefix list.

## Running them

```bash
php artisan serve --port=8000          # in one shell
php artisan queue:work                 # optional; the scripts drain it themselves

python3 tests/e2e/journeys.py          # both signup funnels, both dashboards
python3 tests/e2e/money.py             # the ledger, holds, forfeit and clearing
```

The OTP endpoint allows ten requests a minute, because every real send costs
money — so running both scripts back to back will trip it. That is the throttle
working; wait a minute and run the second one.

`OTP_CHANNEL=log` is required — the scripts read the code out of
`storage/logs/laravel.log`, which is where that channel puts it.

They write real rows to whatever database `.env` points at. Point them at a
scratch database, not one you care about.

## What `money.py` covers

The rules from `reference/relationship_rules.md`, end to end:

- the consent boundary opening only once a customer's categories overlap a
  merchant's audience, and no phone number appearing in lead search before that
- asking costing nothing, and acceptance moving the sync price from available
  to **held** rather than spending it
- acceptance being the single moment a number is disclosed, with the disclosure
  written down
- **R4** both ways: a reward left alone clears and pays, and once cleared it
  cannot be forfeited afterwards
- **R5**: one reward per business ever — a second ask to the same customer is
  refused
- **R6**: the unsync preview stating the cost before the tap, and the forfeit
  returning the *whole* hold to the merchant, platform share included
- the ledger reconciling to zero after all of it

It uses two merchants, because R5 allows a customer exactly one reward per
business — the first proves the forfeit path, the second proves clearing.

The clearing test moves the reward's own `clears_at` backwards rather than the
system clock. The sweep is meant to fire on that column, so that is the thing
worth falsifying; moving `now` would prove the clock works, not the rule.
