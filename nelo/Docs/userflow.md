We’ll cover User Flow (customer side) and Business Flow (merchant side).
Each includes step-by-step navigation, screen logic, and how they connect.

👤 User Flow (Customer Side)

Goal: Help users sync contacts, earn rewards, and discover verified businesses — all while keeping things simple and secure.

1️⃣ Onboarding & Registration

Screens:

Splash Screen → App logo and brief tagline.

Onboarding Slides → Explain concept (“Sync. Earn. Connect.”).

Choose Role Screen → “I’m a User” or “I’m a Business.”

Signup/Login → Email, phone, or Google Sign-in.

Phone Verification → Firebase or SMS OTP verification.

Profile Setup → Name, gender, location, and contact sync permission.

Flow Logic:
→ After verification → user must allow contact access → app syncs local contacts → fetches which of them are also Nelo users.

2️⃣ Home Dashboard

Purpose: User sees earnings, mutual contacts, and sync opportunities.

Main Features:

Wallet Card: Shows ₦ balance + “Earn More” button.

Sync Suggestions: List of users or businesses not yet synced.

Mutual Sync Count: Number of mutuals added.

Discover Businesses: Businesses nearby or related to user interest.

Quick Actions: “Sync All,” “Withdraw,” “Buy Airtime,” “Refer Friends.”

3️⃣ Discover Page

Purpose: Explore verified businesses and sync with them.

Features:

Search Bar (Business name or category)

Business Cards (logo, name, short tagline, and sync button)

Category Filters: Food, Fashion, Tech, Real Estate, etc.

Sync Button: Instantly connects business contact to user’s phonebook.

4️⃣ Syncs Tab

Purpose: Manage all contact connections.

Features:

List of Synced Users/Businesses

Status indicators: “Synced,” “Pending,” “Requested.”

Option to Un-sync or Resync.

Quick filter by “Users,” “Businesses,” or “Nearby.”

Tap → opens a mini profile (with contact info, verification tag, and mutual connections).

5️⃣ Wallet Screen

Purpose: Handle earnings and transactions.

Features:

Balance overview (₦)

Buttons: Withdraw, Buy Airtime, Transaction History

Linked bank account (via Paystack or Flutterwave)

Breakdown:

+₦25 per successful business sync

-₦11 retained by Nelo as fee

6️⃣ Settings Screen

Purpose: Manage preferences and account.

Features:

Profile Info

Notification Settings

Switch Mode → “Switch to Business”

Privacy and Sync Permissions

Logout

🏢 Business Flow (Merchant Side)

Goal: Let verified businesses connect with real customers, manage syncs, and analyze reach.

1️⃣ Registration & Verification

Flow:

Choose “I’m a Business” during onboarding.

Complete KYC Verification: Business name, CAC number (optional for later), category, logo upload.

Approve sync permission for contact access.

Access Business Dashboard once verified.

2️⃣ Business Dashboard (Home)

Main Screen: Displays performance summary and quick tools.

Features:

Header: Greeting, avatar, notification icon.

Earnings Card: Total ₦ earned + “Withdraw” button.

Sync Count: Number of synced users.

Verification Tag: Blue tick if verified.

Quick Summary: “Visible to 2,430 users nearby.”

Action Buttons:

Bulk Sync

Filter Users

Sync Requests

View Insights

Withdraw

Promote Business

3️⃣ Discover Tab

Purpose: Businesses can see potential customers who haven’t synced yet.

Features:

List of nearby users (name, interest, location).

“Request Sync” button.

Option to filter users by demographics or engagement.

4️⃣ Syncs Tab

Purpose: Manage all connections.

Features:

List of all synced users.

Status: Active / Pending / Un-synced.

Quick analytics: total reach, top synced demographics.

Option to remove or resend sync requests.

5️⃣ Wallet Tab

Purpose: Manage financial activity.

Features:

Balance overview

Withdraw earnings

View transaction log

Add funds for promotions

Insights: Average cost per sync, revenue trends.

6️⃣ Analytics Tab

Purpose: Show growth metrics and performance insights.

Widgets:

Reach: Total number of unique users synced.

Sync Rate: Weekly or monthly progress.

Engagement Trends: Sync acceptance rate, most active hours.

Export Option (PDF report).

7️⃣ Settings Tab

Features:

Edit business profile.

Manage verification status.

Switch to User Mode.

Adjust sync preferences (Users only / Businesses only).

Logout.

🔁 Switching Between Modes

Users can switch roles under Settings → “Switch to Business/User Mode” without re-registering.
All synced data remains under the same Nelo ID.

🧩 Summary for Designers
Flow Type	Starting Point	Key Focus	Primary End Goal
User Flow	Onboarding → Dashboard	Contact Sync + Rewards	Earn + Discover Businesses
Business Flow