# Nelo backend

Laravel API for the Nelo marketplace — the customer app, the merchant app, and
the `/admin` panel, from one codebase.

The rules this server enforces are written down in
[`../reference/relationship_rules.md`](../reference/relationship_rules.md). That document
is the specification, not this README, and it is explicit about why the rules
live here:

> The Flutter blocs implement it today; the backend must implement the same
> rules, because the client cannot be trusted to enforce money.

## Running it

```bash
composer install
cp .env.example .env && php artisan key:generate
php artisan migrate --seed
php artisan serve
```

`.env.example` points at MySQL/MariaDB. Tests run on in-memory SQLite
(`phpunit.xml`) so the suite needs no database of its own, but the suite also
runs against MySQL — do that before trusting anything in the ledger, because
SQLite treats `SELECT … FOR UPDATE` as a no-op:

```bash
DB_CONNECTION=mysql DB_DATABASE=nelo_testing ./vendor/bin/pest
```

**Temporal columns are `datetime`, not `timestamp`.** Three reasons, and all of
them bite on MySQL/MariaDB: a non-nullable `TIMESTAMP` with no default gets an
implicit `'0000-00-00'` that strict mode rejects; the *first* `TIMESTAMP`
column in a table can silently acquire `ON UPDATE CURRENT_TIMESTAMP`, which
would rewrite `created_at` on an append-only ledger row; and `TIMESTAMP` dies
in 2038. Use `$table->datetime()` for anything new.

```bash
./vendor/bin/pest                                    # tests
./vendor/bin/pint                                    # formatting
./vendor/bin/phpstan analyse --memory-limit=1G       # static analysis (level 5, clean)
php artisan horizon                                  # queues: sweeper, payouts, media
```

Model property types come from `php artisan ide-helper:models --write`,
generated against the real schema. **Re-run it after a migration** — otherwise
static analysis silently stops checking the columns that changed.

## Where things are

| Path | What lives there |
|---|---|
| `config/nelo.php` | Every commercial rule: the ₦36/₦25/₦11 split, the 5-day clearance window, withdrawal bounds, story lifetimes. Mirrors `nelo/lib/config/constants.dart`. |
| `app/Support/Money.php` | Integer-kobo value object. **No float ever holds money.** |
| `app/Domain/<Context>/` | Single-purpose invokable Actions. Business rules live here, never in a controller. |
| `app/Http/Controllers/Api/V1/{Customer,Business,Shared}/` | Thin: validate, delegate, present. |
| `routes/api/` | Split by audience, not by resource, so a mistake in one file cannot widen access in another. |

## OTP delivery (Termii)

WhatsApp first, SMS as fallback — `app/Services/Messaging/TermiiChannel.php`.

Termii has two OTP mechanisms and only one of them does WhatsApp:

| | Send Token `/api/sms/otp/send` | Send WhatsApp Token `/api/sms/send` |
|---|---|---|
| Channels | `dnd`, `generic` — SMS only | `whatsapp_otp` |
| Who makes the code | Termii, returns a `pin_id` | **You do** |

We use the second. The code is generated and hashed here, so the attempt cap,
the lockout and the resend budget stay on our side of the wire — Termii's job
is delivery, not custody of the secret.

**Before this works in production:**

1. The WhatsApp OTP endpoint is **not enabled on a new Termii account**. Their
   support team has to switch it on. Until they confirm, keep
   `TERMII_WHATSAPP_ENABLED=false` or every signup pays for a failed WhatsApp
   attempt before falling back to SMS.
2. `TERMII_BASE_URL` is **per-account** — Termii routes by regulatory region
   and shows the right host on your dashboard. Do not assume the default.
3. The WhatsApp sender is a registered device name; the SMS sender is an
   approved alphanumeric sender ID, 3–11 characters. They are different values.

SMS rides the `dnd` route rather than `generic`: a verification code is
transactional, and `generic` is blocklisted for a large share of Nigerian
subscribers, so a code sent there silently never arrives.

## Eight things that are easy to get wrong

**Money is kobo.** `Money::fromNaira('25.50')`, never a float. The client models
amounts as `double` for display; the server never does.

**Profiles are separated by token ability, not by route file.** One account can
hold both a customer and a business profile. A token is minted for one of them
and `EnsureActiveProfile` checks the ability, so switching profile issues a new
token rather than widening the one in hand.

**Money moves only through `PostTransaction`.** It is the one place that
enforces balance, idempotency, lock ordering and solvency. Writing to
`balance_kobo` any other way is the exact drift `ReconcileLedger` exists to
catch — and it reports drift rather than repairing it, because a silent fix
hides the bug that caused it.

**A reward and its hold are one transaction.** Splitting them leaves an
unfunded reward that matures, is marked cleared, and only then fails at
capture — a customer looking at money that never existed.

**A phone number is released at acceptance and nowhere else.** Lead search
selects an explicit column whitelist, and `LeadResource` is a whitelist too —
so a column added to `users` later cannot leak by default. Every release
writes a `contact_disclosures` row, which is the NDPA evidence that the
disclosure was consented.

**Erasure anonymises, it does not delete.** The right to erasure and the
obligation to retain financial records both apply, and a ledger with holes in
it is not a ledger. `AnonymiseAccount` destroys the personal data, keeps the
financial skeleton, and keeps the consent records — because "we had consent"
is a claim you must still be able to evidence after the person has gone.

**A webhook that fails must return non-200, and its replay guard must let the
retry through.** Recording the delivery fingerprint stops a replay of work
that *succeeded* — not a replay of work that never happened. Answering 200
after a transient failure means the provider never comes back, and a merchant
who paid is never credited, with a log line as the only trace.

**A failed attempt must survive its own transaction.** `VerifyOtp` returns
failures rather than throwing inside the transaction — throwing would roll back
the attempt counter that records the failure, and the lockout would never
engage. Anything that counts a failure needs the same shape.

## Status

| Phase | State |
|---|---|
| 0 — scaffold, Money, config, routing | Done |
| 1 — identity, OTP (Termii), consent, profiles | Done |
| 2 — ledger, rewards, sweeper | Done |
| 3 — sync lifecycle, discovery, phone boundary | Done |
| 4 — Paystack top-up, payout, webhooks | Done |
| 5 — Bunny stories, signed URLs, moderation | Done |
| 6–7 — admin back office, NDPA | Done (API; UI shell pending, see below) |

215 tests green on **both SQLite and MariaDB 10.4**, PHPStan level 5 clean, `pint` clean,
`migrate:fresh --seed` clean on MariaDB (33 tables, 210 interests seeded).

### The admin UI needs `ext-intl`

The plan called for Filament at `/admin`, and the back office is built — review
queue, payout approval, story moderation, verification tiers, reconciliation
and NDPA export/erasure all exist as domain actions behind
`/api/v1/admin/*`, with the rules and their tests in `app/Domain/`.

The Filament **UI shell** is not installed, because Filament requires
`ext-intl` and this machine's PHP has no `intl` (PECL's `intl` package is a
PHP 5-era build that will not compile against 8.4). Rebuilding PHP was not
something to do unattended. Once `intl` is available:

```bash
composer require filament/filament
php artisan filament:install --panels
```

The panel then wraps the existing models and actions — nothing in
`app/Domain/` changes, because the rules were never in the UI.
