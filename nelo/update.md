Layout Overview
1️⃣ Header Section

Greeting: “Hi, Emmanuel 👋”

Profile Avatar: (tap → opens settings/profile)

Wallet Icon or Balance Shortcut: shows ₦ balance

Notifications Icon: alerts for “new sync requests” or “new offers”

2️⃣ Wallet / Summary Card

💰 Your Balance: ₦2,150
📊 Total Syncs: 86
📅 This Week’s Earnings: ₦625

👉 “Withdraw” button (small, top-right of card)

Purpose: Immediate motivation — they see they can earn.

3️⃣ Discover Businesses Section

Title: “Businesses you may like”

Grid/List of business cards:

Business logo or photo

Name + Category (e.g., “Emeka Fashion” – Clothing)

Location or Distance (e.g., 3 km away)

“Sync Now” button

Tapping “Sync Now” → confirm → adds business to contacts → triggers ₦25 sync logic once mutual.

4️⃣ Activity Feed

Title: Recent Activity

“You synced with D’Fresh Logistics.”

“₦25 earned from a new sync.”

“You’re now connected with 20 verified businesses.”

🟢 Empty state: “Start syncing with businesses you love!”

5️⃣ Explore / Filter

Floating Button: 🔍 Filter Businesses

Filter modal opens:

By category (Fashion, Tech, Food, Services)

By location (use map picker or state/city)

By business verification status

Helps users discover high-quality syncs fast.

Bottom Navigation Bar (5 Tabs)

Icon	Label	Function


Home	Dashboard
Discover	Search for businesses
Syncs	View mutual syncs
Wallet	Withdraw, earnings history
Settings	Manage profile, switch mode



💡 Visual Feel:

Minimalist.

Light green and white theme (brand color: Nelo Green).

Cards have soft elevation and rounded corners (8–12px).

Smooth transitions — tapping “Sync Now” gives visual feedback (success checkmark).





User Flow: Mutual Contact Sync (Designer Brief)
Purpose
Create a simple, mobile-first UI for a Flutter app where customers earn when they mutually sync contacts with businesses. The UI must be clean, fast, and focused on the core flows: registration/consent, discovery/feed, sync (single & bulk), wallet (withdraw/airtime), sync history, and role switching (user ↔ business).
Target audience
Primary: Mobile WhatsApp users in Nigeria who want to earn by connecting with businesses.


Secondary: Small business owners who want verified, targeted WhatsApp contacts.


Assumptions / constraints
Mobile-first (Flutter).


Minimal animations; keep it lightweight for low-spec devices.


No video posting or social engagement in V1 — keep the app focused on syncing + wallet.


Permissions required: write contacts, notifications.


All copy in English; microcopy must be short and clear.



Design principles
Clear affordances for primary actions (Sync, Withdraw).


Trust & transparency: show exact earnings and confirm mutual sync requirement.


Privacy-first: consent screens and visible consent history.


Fast feedback and optimistic UI (show success quickly, but show pending states).


Accessible: large touch targets, readable typography, high contrast.



Key personas
Customer (User): Wants easy earnings and control (only syncs with businesses they choose).


Business: Wants targeted contacts and basic analytics (count of accepted syncs).



Screen list (priority order)
Splash


Welcome / Login / Registration (phone + OTP)


Consent & Onboarding


Main Dashboard (User)


Sync (Single & Bulk)


Sync Confirmation / Contact Write Flow


Sync History


Wallet (Balance, Withdraw, Convert to Airtime)


Settings (Profile, Interests, Permissions, Role Switch)


Business Mode (Dashboard & Customer Discovery)


Notifications


Error / Empty States



Detailed screen-by-screen specs
1. Splash
Elements: centered logo, tagline (one line). Subtle progress indicator.


Duration: 1–2s then auto-navigate.


Animation: simple fade-in.


2. Welcome / Login / Registration
Flow: Welcome → Phone input → Send OTP → OTP verify → Profile form → Consent.


Phone screen:


Input: phone number with country code.


CTA: “Send OTP” (primary).


Copy: “We’ll send an OTP to verify your WhatsApp number.”


OTP screen:


4–6 digit input, resend timer, error state for wrong code.


CTA: “Verify”


Profile screen:


Fields: Full name, State/City (picker), Interests (multi-select chips).


CTA: “Continue to Consent”


Error states: invalid phone, OTP expired.


3. Consent & Onboarding
One-screen modal explaining mutual sync and earnings:


Headline: “You earn ₦25 when you mutually sync”


Bullets (3): you choose businesses; you must save business back; earnings credited on confirmation.


Checkbox: “I agree to be synced only with businesses I approve”


CTA: “Start Earning”


Store timestamp of acceptance in the backend (designer: show small copy “Consent recorded on dd/mm/yyyy”).


4. Main Dashboard (User)
Layout (single-column scrollable):
Top bar:


Left: Profile avatar (small)


Center: Greeting & quick status


Right: Wallet summary (balance) + notification badge


Hero card (prominent):


Wallet balance, “Withdraw” button, “Convert to Airtime” button


Small stat row: Total syncs / Active syncs


Primary CTA below hero: “Sync Now” (opens Sync screen)


Filters row (chips): Location / Category / Interests — persisted per session


Business feed (list or grid):


Business card: Business name, short category, location city, small “Sync” button, status if already synced (tag: “Synced”)


Each card must be tappable to open Business Profile


“My Synced Businesses” (compact horizontal list or a section below feed)


Bottom navigation: Home / Syncs / Wallet / Settings


Design notes:
Business cards should be minimal: logo (or initial), name, category, city, small CTA.


Show only essential info to avoid clutter.


5. Sync Screen (Single & Bulk)
Header: “Select Businesses to Sync”


Search input (top) with placeholder “Search businesses or keywords”


Filters anchor persistent at top (Location, Category)


List view with checkboxes for bulk select:


Each row: checkbox, business name, city, sync CTA (if quick one-tap)


Bulk action bar (sticky bottom) when items selected:


Text: “X selected — Total earning ₦Y” and button “Sync Selected”


Single sync flow:


Tap Sync → show confirmation modal (see Sync Confirmation)


Edge cases:


If business lacks credit show disabled CTA with message “Business currently unavailable”


6. Sync Confirmation & Contact Write Flow
Confirmation modal copy:


Business name, reward amount, mutual sync reminder: “You must save [Business Name] to finalize this sync and receive ₦25.”


Buttons: “Cancel” / “Confirm & Save Contact”


On Confirm:


Request device permission to write contacts. Design the permission prompt UX:


Explain why permission is needed: “We need permission to save the business contact to your phone”


Include “How to manually save” fallback copy


Success state:


Show “Contact saved — ₦25 has been credited” toast


Update wallet instantly (or show pending if finalizing server-side)


Failure:


Permission denied → show step-by-step manual save instructions with a “Confirm I saved it” button (temporary window e.g., 24h)


If still not saved, reverse credit (show clear microcopy)


7. Sync History
Chronological list:


Each item: Business name, date/time, amount credited, status badge (Completed / Pending / Reversed)


Actions: “Unsync” (if within grace period) and “Report business”


Filters: date range, status


Detail screen for item opens sync receipt with transaction id


8. Wallet (Balance, Withdraw, Airtime)
Display: Current balance, pending balance, lifetime earned


Actions:


Withdraw: form to enter bank details / select saved account / request withdrawal


Convert to Airtime: choose network and amount (min/max, instant)


Transaction list: date, type (credit/debit), status


Microcopy: withdrawal processing times, fees (if any)


Security: show KYC CTA if user wants higher withdrawal limits


9. Settings & Profile
Profile: name, phone, location, interests (editable)


Consent record: show date/time and "View Consent Terms"


Toggles:


Allow syncing (on/off)


Pause earnings (temp suspend)


Role switch: button “Switch to Business Mode” (if not set up, start business onboarding)


Permissions: manage contact write permission guidance


Support: Contact / FAQ / Privacy Policy / Terms


10. Business Mode (User can switch)
Business dashboard layout similar in simplicity:


Top: business name, available credits


Quick action: “Find Customers”


Customer discovery list (filter by location/interest)


Select & Sync customers (pay-per-selection)


View basic stats: total customers synced, mutual acceptance rate


Settings: toggle “Allow sync with other businesses”


11. Notifications
List view of events:


Sync credited, withdrawal processed, business messages (if any), system alerts


Each item tappable to related screen


12. Error & Empty States
Empty feed: friendly copy explaining “No businesses in this area yet — try other locations”


Permission denied: clear guidance with steps + screenshots if needed


Offline screen: queue actions and show retry mechanism



Interactions & Microcopy (examples)
Primary CTAs: “Sync Now”, “Withdraw”, “Convert to Airtime”, “Confirm & Save Contact”


Success toast: “Contact saved — ₦25 added to your wallet”


Permission prompt microcopy: “Allow saving contacts so we can complete the mutual sync. Your number is never shared without consent.”


Confirmation modal header: “Confirm Sync”


Error toast: “This business cannot sync right now. Try another.”



Accessibility
Minimum tappable target: 44–48px.


Font sizes: Headline 18–20sp, body 14–16sp.


Contrast ratio: 4.5:1 for text.


Support screen reader labels for buttons and key elements.



Handoff notes (for dev)
Provide the following in handoff:
Component inventory (cards, buttons, chips, modals, lists).


For each component include states: default, hover/press, disabled, loading, error.


Layout grid: mobile width ~360dp baseline, spacing multiples (8pt grid).


Iconography: use simple glyphs without color if used.


Provide copy strings for all microcopy and error messages.


Suggested Flutter widget mapping (for dev reference):
Lists: ListView.builder


Cards: Card or Container with BoxDecoration


Filters: Wrap with ChoiceChip


Bulk select bar: BottomAppBar or sticky Container


Contact write: use flutter_contacts plugin (designer only needs to note permission flow)



Assets & deliverables requested from designer
Low-fidelity wireframes for all screens above (annotated).


High-fidelity mockups for: Onboarding, Dashboard, Sync, Sync Confirmation, Wallet, Settings, Business Mode.


Component library (color palette, typography, button styles, cards, chips, form elements).


Interaction notes: transitions for modals, permission flows, skeleton loaders, error states.


Exported assets (PNG/SVG logos, placeholder business images).


Clickable prototype (Invision/Figma) showing these flows end-to-end (signup → sync → save contact → wallet).



Priorities for V1
Registration + OTP + Consent flow (must be flawless).


Dashboard with Business Feed + Sync single flow + contact write confirmation.


Wallet with crediting and withdraw / airtime purchase.


Sync history & basic settings.


Business Mode minimal (discover customers + sync).


Analytics, fancy visuals and videos — postpone to V2.



Here are five concise bottom-nav labels for Nelo (customer/user) — plus a one-line purpose and suggested icon name for each so your designer/dev can implement immediately:
Home
 Purpose: Dashboard / Earnings summary.
 Icon: home


Discover
 Purpose: Browse businesses by category / location.
 Icon: search or compass


Syncs
 Purpose: Manage pending & completed mutual syncs (single & bulk).
 Icon: sync or link


Wallet
 Purpose: Earnings, withdraw, convert to airtime, transaction history.
 Icon: wallet or credit-card


Profile
 Purpose: Account, settings, switch to Business Mode, consent records.
 Icon: user or person


Accessibility notes: keep each label ≤ 8 characters, use clear icons, and allow badges (e.g., notifications on Discover or Syncs). Want a ready-to-copy Flutter BottomNavigationBarItem snippet using these labels?


