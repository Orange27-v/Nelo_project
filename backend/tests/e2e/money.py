"""The money path, end to end against the live host.

Signs up both sides, sets an audience so the consent boundary opens, funds the
merchant through the ledger, then drives a real sync and watches the sync price
move from available to held and a reward open — with nobody credited yet.

This is the part worth proving against a real database. The ledger, the holds
and the forfeit are the whole product, and they are exactly what a lenient test
double would wave through.

Two merchants, because R5 allows a customer exactly one reward per business
ever: the first proves the forfeit path, the second proves the clearing path.
"""

import json
import subprocess
import sys

sys.path.insert(0, __file__.rsplit("/", 1)[0])

from journeys import call, check, failures, sign_in  # noqa: E402

BACKEND = "/Users/apple/Documents/Nelo Market Place/backend"


def tinker(php):
    """Run a snippet inside the app, for what only an operator could do."""
    result = subprocess.run(
        ["php", "artisan", "tinker", "--execute", php],
        capture_output=True, text=True, cwd=BACKEND, timeout=120,
    )

    return (result.stdout + result.stderr).strip()


def drain():
    """Run the queue until empty, the way a worker would."""
    subprocess.run(
        ["php", "artisan", "queue:work", "--stop-when-empty", "--quiet"],
        capture_output=True, text=True, cwd=BACKEND, timeout=180,
    )


def fund(business_id, naira):
    """Credit a merchant wallet the way a settled top-up would."""
    return tinker(
        f'$b = App\\Models\\Business::find({business_id});'
        ' $w = app(App\\Domain\\Ledger\\Wallet::class);'
        ' app(App\\Domain\\Ledger\\PostTransaction::class)('
        ' type: "topup",'
        ' legs: ['
        f' App\\Domain\\Ledger\\Leg::debit($w->settlement(), App\\Support\\Money::fromNaira({naira})),'
        f' App\\Domain\\Ledger\\Leg::credit($w->forBusiness($b), App\\Support\\Money::fromNaira({naira})),'
        ' ],'
        f' idempotencyKey: "e2e-fund-{business_id}",'
        ' );'
        ' echo $w->forBusiness($b)->fresh()->balance()->kobo;'
    )


def merchant_targeting(slug, name):
    """A funded merchant whose audience includes `slug`."""
    _, token, _ = sign_in("business")

    _, created = call(
        "POST", "/business-profile", token,
        name=name, category="Fashion & Apparel",
        state="Lagos", lga="Ikeja",
        email=f"{name.lower().replace(' ', '')}@example.com",
    )

    token = created["token"]
    business_id = created["business"]["id"]

    call("PUT", "/business/audience", token, **{"audience[]": slug})
    fund(business_id, 1000)

    return token, business_id


def onboarded_customer(slug):
    _, token, _ = sign_in("customer")

    call("PUT", "/customer/location", token, state="Lagos", lga="Ikeja")
    call("PUT", "/customer/interests", token, **{"interests[]": slug})
    call("PUT", "/customer/profile", token, name="Money Tester")
    call("POST", "/customer/consent", token, document_id="terms.user")
    call("PUT", "/me/permissions", token, contact_permission=1)

    _, me = call("GET", "/session", token)

    return token, me["user"]["id"], me["next_step"]


def accept_latest(customer):
    """Accept whichever ask is currently pending."""
    _, requests = call("GET", "/customer/syncs/requests", customer)
    pending = [r for r in requests["data"] if r["status"] == "pending"]

    if len(pending) != 1:
        return None, pending

    status, connection = call(
        "POST", f"/customer/syncs/requests/{pending[0]['id']}/accept", customer)

    return (connection if status == 200 else None), pending


def forfeit_path(customer, customer_id, slug):
    print("\n\033[1mTHE FORFEIT PATH\033[0m")

    merchant, business_id = merchant_targeting(slug, "Money Fashions")

    _, leads = call("GET", "/business/leads", merchant)
    ids = [lead["id"] for lead in leads["data"]]
    check("the boundary opens once categories overlap", customer_id in ids,
          f"{len(ids)} leads")
    check("still no phone number in lead search",
          "+234" not in json.dumps(leads))

    _, wallet = call("GET", "/business/wallet", merchant)
    price = wallet["sync_price_kobo"]
    check("top-up landed", wallet["available_kobo"] == 100000,
          wallet["available_kobo"])
    check("syncs affordable is computed, not guessed",
          wallet["syncs_affordable"] == 100000 // price,
          wallet["syncs_affordable"])

    status, sent = call("POST", "/business/leads/sync", merchant,
                        **{"user_ids[]": customer_id})
    check("bulk ask sends", status == 201 and sent["sent"] == 1, sent)

    _, wallet = call("GET", "/business/wallet", merchant)
    check("asking costs nothing", wallet["available_kobo"] == 100000,
          wallet["available_kobo"])

    _, requests = call("GET", "/customer/syncs/requests", customer)
    check("a pending request carries no number",
          "+234" not in json.dumps(requests["data"]))

    connection, _ = accept_latest(customer)

    if not check("accept succeeds", connection is not None):
        return

    check("acceptance discloses the number",
          connection["counterparty"]["phone"].startswith("+234"))
    check("and opens a reward that is pending, not paid",
          connection["reward"]["status"] == "pending"
          and connection["reward"]["amount_kobo"] == 2500,
          connection.get("reward"))

    _, wallet = call("GET", "/business/wallet", merchant)
    check("merchant available fell by the sync price",
          wallet["available_kobo"] == 100000 - price, wallet["available_kobo"])
    check("and the same amount is held, not spent",
          wallet["held_kobo"] == price, wallet["held_kobo"])

    _, home = call("GET", "/customer/home", customer)
    check("customer has nothing withdrawable yet",
          home["wallet"]["available_kobo"] == 0, home["wallet"])
    check("but the reward is pending", home["wallet"]["pending_kobo"] == 2500,
          home["wallet"]["pending_kobo"])

    _, profile = call("GET", "/customer/profile", customer)
    check("the disclosure was written down", profile["disclosures"] == 1,
          profile["disclosures"])

    # Queued on purpose: a sync must not wait on a push, and the inbox row is
    # written by the same job that would have sent one.
    drain()

    _, inbox = call("GET", "/notifications", customer)
    check("the customer was told somebody wants to sync",
          any("wants to sync" in n["title"] for n in inbox["data"]),
          [n["title"] for n in inbox["data"]])

    _, merchant_inbox = call("GET", "/notifications", merchant)
    check("the merchant was told it was accepted",
          any("accepted" in n["title"] for n in merchant_inbox["data"]),
          [n["title"] for n in merchant_inbox["data"]])

    _, again = call("POST", "/business/leads/sync", merchant,
                    **{"user_ids[]": customer_id})
    check("R5: a second ask to the same customer is refused",
          again["sent"] == 0 and again["skipped"], again)

    _, preview = call(
        "GET",
        f"/customer/syncs/connections/{connection['id']}/unsync-preview",
        customer)
    check("R6: the preview states what unsyncing costs",
          preview["forfeits_reward"] and preview["amount_kobo"] == 2500,
          preview)

    call("POST", f"/customer/syncs/connections/{connection['id']}/unsync",
         customer)

    _, home = call("GET", "/customer/home", customer)
    check("unsyncing forfeits the pending reward",
          home["wallet"]["pending_kobo"] == 0, home["wallet"])

    _, wallet = call("GET", "/business/wallet", merchant)
    check("and the whole hold returns to the merchant",
          wallet["available_kobo"] == 100000 and wallet["held_kobo"] == 0,
          wallet)


def clearing_path(customer, customer_id, slug):
    print("\n\033[1mTHE CLEARING PATH\033[0m")

    merchant, _ = merchant_targeting(slug, "Clearing Fashions")

    call("POST", "/business/leads/sync", merchant,
         **{"user_ids[]": customer_id})

    connection, pending = accept_latest(customer)

    if not check("a second merchant can still ask and be accepted",
                 connection is not None, len(pending)):
        return

    _, wallet = call("GET", "/business/wallet", merchant)
    price = wallet["sync_price_kobo"]

    # The reward's own date is moved back rather than the system clock: the
    # sweep is meant to fire on `clears_at`, so that is the thing to falsify.
    # Moving `now` would prove the clock works, not the rule.
    tinker(
        f'App\\Models\\Reward::where("connection_id", {connection["id"]})'
        '->update(["clears_at" => now()->subMinute()]);'
    )

    swept = tinker(
        'echo app(App\\Domain\\Rewards\\SweepMaturedRewards::class)();')
    check("the sweep picks up the matured reward",
          swept.strip().endswith("1"), swept[-40:])

    drain()

    _, home = call("GET", "/customer/home", customer)
    check("R4: the reward cleared into the withdrawable balance",
          home["wallet"]["available_kobo"] == 2500, home["wallet"])
    check("and stopped being pending", home["wallet"]["pending_kobo"] == 0,
          home["wallet"])

    _, wallet = call("GET", "/business/wallet", merchant)
    check("the merchant's hold was captured, not returned",
          wallet["held_kobo"] == 0
          and wallet["available_kobo"] == 100000 - price, wallet)

    _, inbox = call("GET", "/notifications", customer)
    check("the customer was told the money is theirs",
          any("yours" in n["title"] for n in inbox["data"]),
          [n["title"] for n in inbox["data"]][:4])

    _, preview = call(
        "GET",
        f"/customer/syncs/connections/{connection['id']}/unsync-preview",
        customer)
    check("R4 from the other side: a cleared reward cannot be forfeited",
          preview["forfeits_reward"] is False, preview)


def main():
    _, catalogue = call("GET", "/interests")
    slug = catalogue["data"][0]["slug"]

    customer, customer_id, next_step = onboarded_customer(slug)
    check("customer finished the funnel", next_step == "done", next_step)

    forfeit_path(customer, customer_id, slug)
    clearing_path(customer, customer_id, slug)

    print("\n\033[1mTHE BOOKS\033[0m")
    reconciled = tinker(
        'echo app(App\\Domain\\Ledger\\ReconcileLedger::class)()'
        ' ? "BALANCED" : "BROKEN";')
    check("every account nets to zero", "BALANCED" in reconciled,
          reconciled[-60:])

    print()
    if failures:
        print(f"\033[31m{len(failures)} failed:\033[0m")
        for failure in failures:
            print("  -", failure)
        return 1

    print("\033[32mEverything passed.\033[0m")
    return 0


if __name__ == "__main__":
    sys.exit(main())
