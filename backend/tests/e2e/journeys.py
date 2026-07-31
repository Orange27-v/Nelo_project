"""End-to-end run against the live Laravel host.

Exercises the two journeys the plan names, using the same endpoints and the
same payload shapes the Flutter repositories send. Anything that only passes
because a test double was lenient shows up here.
"""

import json
import random
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

API = "http://127.0.0.1:8000/api/v1"
LOG = "/Users/apple/Documents/Nelo Market Place/backend/storage/logs/laravel.log"

failures = []


def call(method, path, token=None, **fields):
    data = urllib.parse.urlencode(fields, doseq=True).encode() if fields else None

    request = urllib.request.Request(
        f"{API}{path}",
        data=data,
        method=method,
        headers={
            "Accept": "application/json",
            **({"Authorization": f"Bearer {token}"} if token else {}),
        },
    )

    try:
        with urllib.request.urlopen(request) as response:
            body = response.read().decode()
            return response.status, (json.loads(body) if body else {})
    except urllib.error.HTTPError as error:
        body = error.read().decode()
        try:
            return error.code, json.loads(body)
        except json.JSONDecodeError:
            return error.code, {"raw": body[:200]}


def check(label, ok, detail=""):
    mark = "\033[32m✓\033[0m" if ok else "\033[31m✗\033[0m"
    print(f"  {mark} {label}{('  — ' + str(detail)) if detail else ''}")
    if not ok:
        failures.append(label)
    return ok


# The real Nigerian mobile prefixes the API accepts. Generating "080" plus
# random digits produced 0800 and 0804 about half the time, which the
# validator correctly refuses — the test data was wrong, not the rule.
PREFIXES = (
    ["70" + d for d in "123456789"]
    + ["80" + d for d in "123456789"]
    + ["81" + d for d in "0123456789"]
    + ["90" + d for d in "123456789"]
    + ["91" + d for d in "1235678"]
)


def phone():
    body = "".join(random.choice("0123456789") for _ in range(7))

    return "0" + random.choice(PREFIXES) + body


def latest_code():
    """The OTP, read from the log. OTP_CHANNEL=log puts it there in full."""
    out = subprocess.run(
        ["grep", "-o", r'"code":"[0-9]\{6\}"', LOG],
        capture_output=True, text=True,
    ).stdout.strip().splitlines()

    return re.search(r"\d{6}", out[-1]).group() if out else None


def sign_in(profile):
    number = phone()

    status, body = call("POST", "/auth/otp/request", phone=number,
                        purpose="signup")

    if status == 429:
        # The OTP endpoint allows ten a minute, because every real send costs
        # money. Running both scripts back to back trips it, which is the
        # throttle working rather than a failure worth debugging.
        raise SystemExit(
            "\n\033[33mThrottled by the OTP limit (10/min).\033[0m"
            " Wait a minute and run again."
        )

    assert status in (200, 202), f"otp request failed: {status} {body}"

    status, body = call(
        "POST", "/auth/otp/verify",
        phone=number, code=latest_code(), profile=profile,
    )
    assert status in (200, 201), f"otp verify failed: {status} {body}"

    return number, body["token"], body


def customer_journey():
    print("\n\033[1mCUSTOMER\033[0m")

    number, token, session = sign_in("customer")
    check("signs up and gets a token", bool(token))
    check("funnel starts at location", session["next_step"] == "location",
          session["next_step"])

    _, body = call("PUT", "/customer/location", token, state="Lagos", lga="Ikeja")
    check("location advances the funnel", body["next_step"] == "interests",
          body["next_step"])

    _, catalogue = call("GET", "/interests")
    slug = catalogue["data"][0]["slug"]

    _, body = call("PUT", "/customer/interests", token, **{"interests[]": slug})
    check("interests advance the funnel", body["next_step"] == "profile",
          body["next_step"])

    _, body = call("PUT", "/customer/profile", token, name="E2E Tester")
    check("profile advances the funnel", body["next_step"] == "terms",
          body["next_step"])

    check("session carries the legal version",
          isinstance(body.get("legal_version"), str), body.get("legal_version"))

    _, body = call("POST", "/customer/consent", token, document_id="terms.user")
    check("consent advances the funnel",
          body["next_step"] == "contact_permission", body["next_step"])

    _, body = call("PUT", "/me/permissions", token, contact_permission=1)
    check("permissions complete the funnel", body["next_step"] == "done",
          body["next_step"])

    status, home = call("GET", "/customer/home", token)
    check("home aggregate loads", status == 200 and "wallet" in home)
    check("balance starts at zero", home["wallet"]["available_kobo"] == 0)

    status, profile = call("GET", "/customer/profile", token)
    check("profile screen loads", status == 200 and "activity" in profile)
    check("nobody holds the number yet", profile["disclosures"] == 0)

    status, wallet = call("GET", "/customer/wallet", token)
    check("wallet loads", status == 200)
    check("cannot withdraw an empty balance",
          wallet["withdrawal"]["can_withdraw"] is False)

    status, inbox = call("GET", "/notifications", token)
    check("inbox loads", status == 200 and inbox["data"] == [])

    status, _ = call("GET", "/banks", token)
    # No Paystack key in this environment, so a 502 is the honest answer.
    check("bank list is reachable and authenticated", status in (200, 502),
          status)

    status, _ = call("GET", "/business/home", token)
    check("a customer token cannot reach the business side", status == 403,
          status)

    return number, token


def business_journey(customer_token):
    print("\n\033[1mBUSINESS\033[0m")

    _, token, _ = sign_in("business")

    status, body = call(
        "POST", "/business-profile", token,
        name="E2E Fashions", category="Fashion & Apparel",
        state="Lagos", lga="Ikeja", email="e2e@example.com",
    )
    check("creates the profile and returns a business token",
          status in (200, 201) and body.get("token"), status)

    token = body.get("token", token)

    status, home = call("GET", "/business/home", token)
    check("dashboard loads", status == 200 and "wallet" in home)
    check("no acceptance rate before anything is answered",
          home["summary"]["acceptance_rate"] is None)
    check("cannot afford a sync on an empty wallet",
          home["wallet"]["syncs_affordable"] == 0)

    status, insights = call("GET", "/business/insights?period=7", token)
    check("insights load", status == 200 and insights["period_days"] == 7)
    check("empty insights are empty, not invented",
          insights["stories"] == [] and insights["syncs_by_location"] == [])

    status, leads = call("GET", "/business/leads", token)
    check("lead search loads", status == 200)

    body = json.dumps(leads)
    check("no phone number in lead search",
          "+234" not in body and '"phone"' not in body)

    status, _ = call("GET", "/customer/home", token)
    check("a business token cannot reach the customer side", status == 403,
          status)

    return token


def sync_mechanic(customer_token, business_token):
    """The consent boundary, which is the thing the whole product rests on."""
    print("\n\033[1mTHE CONSENT BOUNDARY\033[0m")

    status, leads = call("GET", "/business/leads", business_token)

    # The E2E customer chose the first catalogue interest; whether they appear
    # depends on the audience this business set, which it has not.
    check("a business with no audience reaches nobody",
          status == 200 and leads["data"] == [],
          f"{len(leads.get('data', []))} leads")

    status, _ = call("GET", "/customer/syncs/requests", customer_token)
    check("customer sync requests load", status == 200)

    status, _ = call("GET", "/customer/syncs/connections", customer_token)
    check("customer connections load", status == 200)


def main():
    status, _ = call("GET", "/interests")
    if status != 200:
        print("Server is not answering on", API)
        return 1

    number, customer_token = customer_journey()
    business_token = business_journey(customer_token)
    sync_mechanic(customer_token, business_token)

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
