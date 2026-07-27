# Nelo — User (Customer) Flow: Splash Screen → Dashboard

**Scope:** Customer role only, cold launch through first landing on the dashboard.
**Platform:** Flutter (Android + iOS)
**Routing model:** Declarative. `lib/app.dart` holds a single `BlocBuilder<AuthBloc, AuthState>` that switches on `AuthStatus`. Every step below is a *state*, not a pushed route.

Status key: **✅ Built** · **⚠️ Built, deviates from spec** · **❌ Not wired**

---

## 1. Flow at a glance

```
                        ┌──────────────┐
                        │ SplashScreen │  AppStarted
                        └──────┬───────┘
                               │  read session (logged in? onboarded? role?)
              ┌────────────────┼────────────────┐
              │                │                │
      logged in + role    onboarded         first launch
              │                │                │
              ▼                ▼                ▼
      ┌───────────────┐  ┌──────────┐   ┌──────────────────┐
      │   DASHBOARD   │  │AuthScreen│   │ OnboardingScreen │
      │  (fast path)  │  └────┬─────┘   │   (3 slides)     │
      └───────────────┘       │         └────────┬─────────┘
                              │◄─────────────────┘
                              │
                   ┌──────────┴──────────┐
                "Sign in"            "Sign up"
                     │                    │
                     ▼                    ▼
              ┌────────────┐    ┌─────────────────────┐
              │LoginScreen │    │ RoleSelectionScreen │
              └─────┬──────┘    └──────────┬──────────┘
                    │                 "Customer"
                    │                      ▼
                    │           ┌────────────────────┐
                    │           │ PhoneNumberScreen  │
                    │           └──────────┬─────────┘
                    │                      │
                    └──────────┬───────────┘
                               ▼
                    ┌─────────────────────┐
                    │    VerifyScreen     │  OTP via WhatsApp
                    └──────────┬──────────┘
                               │
                  ┌────────────┴────────────┐
             login path                signup path
                  │                          │
                  │                          ▼
                  │              ┌───────────────────────┐
                  │              │  CountryPickerScreen  │  State + LGA
                  │              └───────────┬───────────┘
                  │                          ▼
                  │              ┌───────────────────────┐
                  │              │  InterestPickerScreen │
                  │              └───────────┬───────────┘
                  │                          ▼
                  │              ┌───────────────────────┐
                  │              │  SetUpProfileScreen   │
                  │              └───────────┬───────────┘
                  │                          ▼
                  │              ┌───────────────────────┐
                  │              │ TermsConditionsScreen │  consent + timestamp
                  │              └───────────┬───────────┘
                  │                          ▼
                  │              ┌───────────────────────┐
                  │              │ContactPermissionScreen│  ← required for payouts
                  │              └───────────┬───────────┘
                  │                          ▼
                  │              ┌───────────────────────┐
                  │              │NotificationPermission │
                  │              └───────────┬───────────┘
                  │                          ▼
                  │              ┌───────────────────────┐
                  │              │    WelcomeScreen      │
                  │              └───────────┬───────────┘
                  │                          │
                  └──────────────┬───────────┘
                                 ▼
                        ┌─────────────────┐
                        │ DashboardScreen │
                        │  tab index 0    │
                        └─────────────────┘
```

**Step count:** 3 screens to reach signup, 8 screens inside the signup funnel, 12 total from cold launch to dashboard.

---

## 2. Screen-by-screen

### 2.1 Splash Screen ✅

**File:** `lib/screens/shared/splash_screen.dart`
**State:** `AuthStatus.initial` → `AuthStatus.loading`

| | |
|---|---|
| **Purpose** | Brand moment while the session is resolved |
| **UI** | Full-bleed `kPrimaryColor` background · white app logo SVG (120×120) · wordmark "Nelo" 48sp/w700 · Lottie loader pinned bottom |
| **Entry** | Cold launch only |
| **Duration** | Until session resolution completes (floor 1.5s, ceiling 4s) |
| **User action** | None — not interactive, not dismissible |

**Work performed during splash** — `AppStarted` → `AuthBloc._onAppStarted`:

1. Read `is_logged_in` (bool)
2. Read `onboarding_completed` (bool)
3. Read `user_role` (string, nullable)

**Branch:**

| Condition | Next state | Lands on |
|---|---|---|
| `loggedIn && role != null` | `authenticated` | **Dashboard** (fast path — skips everything) |
| `onboardingCompleted` | `unauthenticated` | Auth Screen |
| otherwise | `onboardingRequired` | Onboarding Screen |

**Edge cases**
- No network: session read is local (`SharedPreferences`), so splash must still resolve. Never block the splash on a network call.
- Corrupt/partial session (`loggedIn == true` but `role == null`): falls through to Auth Screen. Correct — do not guess a role.
- Session expiry (once the backend is live): if token refresh fails, clear the session and route to Auth Screen rather than the dashboard.

> ⚠️ **Deviation:** `auth_bloc.dart:87` runs a hardcoded `Future.delayed(Duration(seconds: 2))` *before* the session reads, so real work is added on top of the 2s rather than absorbed by it. Spec calls for `Future.wait([minimumSplash, bootstrap])`.

---

### 2.2 Onboarding Carousel ✅

**File:** `lib/screens/onboarding/onboarding_screen.dart`
**State:** `AuthStatus.onboardingRequired`

| | |
|---|---|
| **Purpose** | Explain the value proposition before asking for anything |
| **UI** | `PageView` of slides (content from `models/onboarding_content.dart`) · dot indicator · `[Skip]` `[Continue]` · final page shows a single full-width `[Let's Get Started]` |
| **Entry** | First launch only |
| **Exit** | Either button → `OnboardingCompleted` → `unauthenticated` |

**Required narrative** (per `doc.md` lines 1191–1203) — the three things a first-time user must understand:
1. You choose which businesses to sync with
2. You earn ₦25 per mutual sync
3. You must save the business back for it to count

**Edge cases**
- Skip must be treated as completion — persist `onboarding_completed = true` on **both** paths.
- Back-swipe on the first page: no-op, do not exit the app.

> ⚠️ **Deviation:** `_onOnboardingCompleted` (`auth_bloc.dart:107`) never calls `setOnboardingCompleted(true)`. Combined with `RoleSelectionScreen` calling `clearAll()` (`role_selection_screen.dart:37`), a user who skips and then abandons signup sees the carousel again on next launch.

---

### 2.3 Auth Screen ✅

**File:** `lib/screens/auth/auth_screen.dart`
**State:** `AuthStatus.unauthenticated`

| | |
|---|---|
| **Purpose** | Fork between new and returning users |
| **UI** | Logo · "Let's Get Started!" · subtitle · `[Sign up]` primary · `[Sign in]` faded · Privacy Policy · Terms of Service |
| **Exit** | `[Sign up]` → Role Selection · `[Sign in]` → Login |

**Edge cases**
- This is the resting state for logged-out users; it must be reachable with an empty back stack.
- Privacy Policy and Terms must open real content — they are the legal basis for the consent model.

> ⚠️ Both legal links are empty handlers (`auth_screen.dart:74`, `94`).

---

### 2.4 Role Selection ✅

**File:** `lib/screens/onboarding/role_selection_screen.dart`

| | |
|---|---|
| **Purpose** | Set the account type before collecting any data |
| **UI** | Two cards — **Customer** and **Business** — each with icon, title, description · "Already have an account? Log in" |
| **Customer action** | `RoleSelected('customer')` → persist role → Phone Number Screen |

**Copy fix required:** the Customer card currently reads *"For individuals managing personal finances, savings, and expenses"* (`role_selection_screen.dart:77`) — inherited from a fintech template. It should describe earning by syncing with businesses.

**Edge cases**
- Do not call `clearAll()` here — it wipes the onboarding flag (see 2.2). Clear only auth keys.
- Role must survive process death mid-funnel; it is persisted immediately, which is correct.

---

### 2.5 Phone Number Entry ✅

**File:** `lib/screens/auth/phone_number_screen.dart`

| | |
|---|---|
| **Purpose** | Capture the WhatsApp number that anchors the account |
| **UI** | Country-code field defaulting to +234 · number input · explanatory copy · `[Continue]` |
| **Copy** | "We'll send an OTP to verify your WhatsApp number." |
| **Action** | `VerificationRequired(role: 'customer', isSignUp: true, identifier: <phone>, verificationMethod: 'WhatsApp')` |

**Validation**
- Nigerian mobile format; strip leading `0` when combining with `+234`
- Reject obvious non-mobile prefixes before spending an SMS
- Disable `[Continue]` until valid — every submit costs money (Kudisms is billed per message)

**Edge cases**
- Number already registered → route to login with the number prefilled, do not silently create a duplicate.
- Rate limit resends per number per hour, server-side.

---

### 2.6 OTP Verification ✅

**File:** `lib/screens/auth/verify_screen.dart`
**State:** `AuthStatus.needsVerification`

| | |
|---|---|
| **Purpose** | Prove the user controls the WhatsApp number |
| **UI** | 4–6 digit code input · masked identifier ("Sent to +234 80•• ••• 6088") · resend countdown · `[Verify]` |
| **Provider** | Kudisms API |
| **Action** | `VerificationCompleted` |

**Branch** — `AuthBloc._onVerificationCompleted`:

| Condition | Next state |
|---|---|
| `isSignUp && !isForgotPassword` | `needsCountrySelection` → continue funnel |
| otherwise (login) | `authenticated` → **Dashboard** |

**Edge cases**
- Wrong code: inline error, keep the digits, do not clear the field
- Expired code: prompt resend, do not auto-resend
- Resend cooldown: 60s, visible countdown
- Attempt cap: lock after 5 failures, cool-down before retry
- **Back button:** must step back to Phone Number Entry

> ⚠️ **Deviation:** back dispatches `VerificationCancelled` → `unauthenticated` (`verify_screen.dart:77`), dropping the user to the Auth Screen and discarding the entire funnel context including role. Should return to phone entry with state intact.

---

### 2.7 Location — State & LGA ✅

**File:** `lib/screens/onboarding/country_picker_screen.dart`
**State:** `AuthStatus.needsCountrySelection`

| | |
|---|---|
| **Purpose** | Location is a primary targeting axis for businesses paying per sync |
| **UI** | Cascading State → LGA pickers (`nigeria_lg_state_city`) · `[Continue]` disabled until both set |
| **Action** | `CountrySelected('Nigeria')` then `LocationSelected(state, lga)` → `needsInterestSelection` |

**Note:** `LocationSelectionScreen` is a second, unused implementation of this step. Delete it to avoid drift.

---

### 2.8 Interest Selection ✅

**File:** `lib/screens/onboarding/user/interest_picker_screen.dart`
**State:** `AuthStatus.needsInterestSelection`

| | |
|---|---|
| **Purpose** | Defines which businesses may reach this user — the consent boundary |
| **UI** | Multi-select chips: Fashion, Hair, Food, Tech, Services, Real Estate, Electronics, Jewelry |
| **Rule** | Minimum 1, no maximum |
| **Action** | `InterestsSelected(list)` → `needsUserProfile` |

**Why it matters:** `doc.md` line 31 — *"Customers can only sync businesses in their chosen categories."* These selections must filter Discover downstream.

> ⚠️ `app.dart:80` passes `isBusiness: state.role == 'user' || state.role == 'customer'` — evaluates to **true** for customers. Inverted or misnamed; needs resolving.

---

### 2.9 Profile Setup ✅

**File:** `lib/screens/onboarding/user/set_up_profile_screen.dart`
**State:** `AuthStatus.needsUserProfile`

| | |
|---|---|
| **Purpose** | Human-readable identity for the business-facing card |
| **Fields** | Full name (required) · gender (optional) · avatar (optional) |
| **Action** | `UserProfileSelected(...)` → `needsTermsAcceptance` |

Location and interests are already captured (2.7, 2.8) — do not ask twice.

---

### 2.10 Terms & Consent ✅

**File:** `lib/screens/onboarding/user/terms_conditions_screen.dart`
**State:** `AuthStatus.needsTermsAcceptance`

| | |
|---|---|
| **Purpose** | The legal and product basis of the whole marketplace |
| **UI** | Scrollable terms · headline "You earn ₦25 when you mutually sync" · 3 bullets (you choose; you must save back; credited on confirmation) · checkbox **"I agree to be synced only with businesses I approve"** · `[Start Earning]` |
| **Action** | `TermsAccepted` → `contactPermission` |

**Must persist:** acceptance timestamp + terms version. Surfaced later in Settings as *"Consent recorded on dd/mm/yyyy"* (`doc.md` lines 1206, 1376). This is the record you would rely on in a dispute.

**Edge cases**
- `[Start Earning]` disabled until the checkbox is ticked
- Declining is a valid outcome — exit to Auth Screen, do not trap the user

> ⚠️ `TermsAccepted` (`auth_bloc.dart:72`) only flips status; no timestamp is stored.

---

### 2.11 Contact Permission ❌ NOT WIRED

**File:** `lib/screens/onboarding/contact_permission_screen.dart` — exists, unreachable
**Proposed state:** `AuthStatus.needsContactPermission`

| | |
|---|---|
| **Purpose** | Grant the write-contacts permission every ₦25 payout depends on |
| **UI** | Illustration · rationale copy · `[Allow Access]` primary · `[Not now]` secondary |
| **Copy** | "Allow saving contacts so we can complete the mutual sync. Your number is never shared without consent." |
| **Action** | Request `Permission.contacts` → Notification Permission |

**Why here and not later:** the sync flow cannot complete without this grant. Asking mid-sync — at the moment money is on the line — is the worst possible time, and a denial there strands a paid transaction. `Docs/appflow.md` places it in the funnel; the build lost it.

**Edge cases**
- **Denied:** continue to the dashboard anyway, but flag the account as `contactPermission: false` and show a persistent banner. Block the sync CTA with an explainer rather than failing after payment.
- **Permanently denied** (Android "Don't ask again" / iOS second denial): the in-app prompt no longer surfaces a system dialog — deep-link to app settings instead.
- iOS and Android request flows differ; handle both.

---

### 2.12 Notification Permission ❌ NOT WIRED

**File:** `lib/screens/onboarding/notification_permission_screen.dart` — exists, reachable only from 2.11

| | |
|---|---|
| **Purpose** | Sync confirmations, earnings credited, withdrawal status |
| **UI** | Illustration · rationale · `[Enable Notifications]` · `[Skip]` |
| **Action** | Request notification permission → Welcome |

Lower stakes than 2.11 — skipping is fine and must not block completion.

---

### 2.13 Welcome / Success ✅

**File:** `lib/screens/onboarding/user/welcome_screen.dart`
**State:** `AuthStatus.showingSuccess`

| | |
|---|---|
| **Purpose** | Confirm the account exists and point at the first action |
| **UI** | Confetti (`widgets/confetti_animation.dart`) · "You're all set, [Name]!" · `[Start Syncing]` |
| **Action** | `WelcomeDismissed` → **`authenticated`** |

> ⚠️ **Deviation — highest-impact issue in this flow.** `_onWelcomeDismissed` (`auth_bloc.dart:76-81`) emits `const AuthState(status: unauthenticated)`, discarding role and dropping the user at **login** to complete a **second OTP**. The user has already verified this number minutes earlier.
>
> Cost: two paid SMS per signup, and a forced re-authentication at the point of peak intent — the single worst place to put friction.
>
> **Spec:** verification at 2.6 already established identity. Set `is_logged_in = true` and emit `authenticated`. If a deliberate policy requires re-login, it should at minimum reuse the existing session rather than re-sending an OTP.

---

### 2.14 Dashboard — Landing ⚠️

**File:** `lib/screens/user/dashboard/dashboard_screen.dart` (shell) · `lib/screens/user/widgets/home_screen.dart` (tab 0)
**State:** `AuthStatus.authenticated` + `role != 'business'`

**Shell:** `Scaffold` + `BottomNavigation`, driven by `NavigationBloc.userIndex`, landing on index 0.

| Index | Tab | Screen |
|---|---|---|
| 0 | Home | `HomeScreen` |
| 1 | Discover | `DiscoverScreen` |
| 2 | Syncs | `SyncsScreen` |
| 3 | Wallet | `WalletScreen` |
| 4 | Profile | `ProfileScreen` |

**Home composition, top to bottom — target state:**

1. **App bar** — greeting, avatar (→ Settings), notification bell
2. **Balance card** — **two figures**: `Available` (withdrawable) and `Pending` ("clears in 5 days after verification") per `doc.md` 2064–2072
3. **Primary CTA — `[Sync Now]`** → Discover
4. **Quick actions** — Discover Businesses · Sync History · Withdraw
5. **Discover businesses** — horizontal cards filtered by the user's interests (2.8) and location (2.7)
6. **Info section** — how earning works, for first-session users
7. **Activity feed** — recent syncs and credits

**First-session empty states** (a brand-new account has no data — this is the state most users actually see first):

| Component | Empty copy |
|---|---|
| Balance | `₦0.00 available` · `₦0.00 pending` |
| Activity feed | "No activity yet — sync with your first business to start earning ₦25." |
| Discover | If no businesses match interests + location: "No businesses in your area yet — try adding more interests." |

> ⚠️ **Deviations at the landing screen:**
> - Quick Actions are **Electricity · Airtime · Data · Other**, all `onTap: () {}` (`action_buttons.dart:10-48`) — fintech template remnants
> - **No `[Sync Now]` CTA exists** anywhere on Home, despite being the doc's primary action (`doc.md` 1232)
> - Balance card shows one figure labelled "Total Earnings" — no Available/Pending split (`balance_card.dart:46-75`)
> - The most prominent control is a floating **Withdrawal** FAB (`home_screen.dart:58`), pushing cash-out before the user has earned anything
> - Tab 4 "Profile" renders a *"Complete your profile"* form with a dead back button; Settings (and the only logout) is reachable solely via the app-bar avatar

---

## 3. Alternate entry paths

### 3.1 Returning user, session valid
`Splash → Dashboard`. One screen. This is the path most launches take and it must stay fast — keep bootstrapping local.

### 3.2 Returning user, logged out
`Splash → Auth Screen → Login → OTP → Dashboard`

> ⚠️ Login derives role from `email.contains('business')` (`login_screen.dart:31`). Any customer whose address contains "business" lands in merchant mode. Role must come from the backend on authentication.

### 3.3 Forgot password
`Login → ForgotPasswordScreen → VerifyScreen (isForgotPassword: true) → ResetPasswordScreen → Login`

Note this branch is password-based while signup is OTP-based — the account model needs to settle on one (see §5).

### 3.4 Interrupted signup
Process death mid-funnel currently loses everything except the persisted `user_role`; the user restarts at the Auth Screen. Given the funnel is 8 screens, each completed step should be persisted so it can resume in place.

---

## 4. State reference

`AuthStatus` values traversed by the customer signup path, in order:

```
initial → loading → onboardingRequired → unauthenticated → needsVerification
   → needsCountrySelection → needsInterestSelection → needsUserProfile
   → needsTermsAcceptance → [needsContactPermission] → [needsNotificationPermission]
   → showingSuccess → authenticated
```

Bracketed states do not yet exist and must be added to the enum (`auth_state.dart:3`) and the `app.dart` switch.

**Persisted keys** (`SessionService`):

| Key | Written at | Read at |
|---|---|---|
| `user_role` | Role Selection (2.4) | Splash |
| `is_logged_in` | Verification (login) / Welcome (signup) | Splash |
| `onboarding_completed` | Carousel exit (2.2) | Splash |

---

## 5. Open decisions

| # | Question | Recommendation |
|---|---|---|
| 1 | Auto-authenticate after signup, or force re-login? | **Auto-authenticate.** Saves an SMS and removes friction at peak intent. Changes current behavior — needs sign-off. |
| 2 | Password or OTP-only? | Signup is OTP-only, but Login and Forgot-Password are password-based — a signed-up user has no password to log in with. **This is a live contradiction in the flow.** Recommend OTP-only throughout. |
| 3 | Contact permission denied — hard block or soft? | **Soft.** Land on the dashboard, flag the account, block the sync CTA with an explainer. |
| 4 | Resume interrupted signup? | Yes — persist each completed step. 8 screens is too long to restart. |
| 5 | Onboarding carousel slide count | 3 slides, matching the three consent bullets in 2.10 |

---

## 6. Build gap summary

| Step | Status | Action needed |
|---|---|---|
| 2.1 Splash | ⚠️ | Replace fixed 2s delay with `Future.wait` |
| 2.2 Carousel | ⚠️ | Persist `onboarding_completed` on both exits |
| 2.3 Auth | ⚠️ | Wire Privacy Policy / Terms links |
| 2.4 Role Selection | ⚠️ | Rewrite customer copy; stop calling `clearAll()` |
| 2.5 Phone | ✅ | — |
| 2.6 OTP | ⚠️ | Back should return to phone entry, not reset auth |
| 2.7 Location | ✅ | Delete unused `LocationSelectionScreen` |
| 2.8 Interests | ⚠️ | Fix inverted `isBusiness` argument |
| 2.9 Profile | ✅ | — |
| 2.10 Terms | ⚠️ | Persist consent timestamp + version |
| 2.11 Contact permission | ❌ | Add state, wire into funnel |
| 2.12 Notification permission | ❌ | Add state, wire into funnel |
| 2.13 Welcome | ⚠️ | Emit `authenticated`, not `unauthenticated` |
| 2.14 Dashboard | ⚠️ | Add `[Sync Now]`, split balance, replace Quick Actions, fix Profile tab |

---

*Companion documents: `doc.md` (product + business model) · `Docs/appflow.md` (original intended routing) · `Docs/userflow.md` (feature inventory)*
