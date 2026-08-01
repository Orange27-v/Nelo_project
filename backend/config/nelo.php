<?php

declare(strict_types=1);

/*
|--------------------------------------------------------------------------
| Nelo marketplace rules
|--------------------------------------------------------------------------
|
| The commercial terms of the marketplace, in one place. These mirror
| `nelo/lib/config/constants.dart` on the client, but the client's copy is
| for display only — `relationship_rules.md` is explicit that the server is
| what enforces them, "because the client cannot be trusted to enforce money".
|
| Every amount is in KOBO. There are no floats anywhere near money.
|
*/

return [

    /*
    |--------------------------------------------------------------------------
    | The sync price and how it splits
    |--------------------------------------------------------------------------
    |
    | A business pays `sync_price` for one connection that holds. Of that, the
    | customer receives `reward` and the platform keeps `platform_fee`. The
    | split must be exhaustive — asserted by a test, because a gap here is
    | money that exists on one side of the ledger and not the other.
    |
    */

    'sync_price_kobo' => 3_600,     // ₦36 — doc.md:104
    'reward_kobo' => 2_500,         // ₦25 — kSyncRewardAmount
    'platform_fee_kobo' => 1_100,   // ₦11 — doc.md:116

    /*
    |--------------------------------------------------------------------------
    | Clearance window
    |--------------------------------------------------------------------------
    |
    | Days a connection must survive before its reward clears. This is a
    | CONDITION, not a payment delay: if the customer breaks the connection
    | inside the window the reward is forfeited, not postponed. See
    | relationship_rules.md R2, and kEarningsClearanceDays on the client.
    |
    */

    'clearance_days' => 5,

    /*
    |--------------------------------------------------------------------------
    | Withdrawals
    |--------------------------------------------------------------------------
    |
    | Paystack will process whatever it is handed, so these bounds only exist
    | if we enforce them — see doc.md:2090. The client checks them too, for a
    | decent error message, but that check is a courtesy and not a control.
    |
    */

    'withdrawal' => [
        'min_kobo' => 50_000,        // ₦500 — kMinWithdrawal
        'max_kobo' => 3_000_000,     // ₦30,000 — kMaxWithdrawal
        'daily_max_kobo' => 6_000_000, // ₦60,000 across all payouts in a day
        'auto_approve_below_kobo' => 1_000_000, // above ₦10,000 an admin approves
    ],

    /*
    |--------------------------------------------------------------------------
    | Stories
    |--------------------------------------------------------------------------
    |
    | How long a posted story stays visible, by plan. Free gets one hour, paid
    | plans get a day — business_promotion_screen.dart:39-49. The signed CDN
    | URL's lifetime is derived from this, so an expired story cannot be
    | replayed from a link someone kept.
    |
    */

    'stories' => [
        'lifetimes' => [
            'free' => 3_600,      // 1 hour, in seconds
            'pro' => 86_400,      // 24 hours
            'max' => 86_400,
        ],
        /*
         * The longest video a business may publish. Long-form is the point of
         * the rewarded-view product — a merchant buys watch time, not a
         * six-second glance — but it has to be bounded, because everything
         * downstream of it is billed: encoding, storage, and egress on every
         * play.
         */
        'max_duration_seconds' => 5_400, // 90 minutes

        /*
         * 15 minutes, or long enough to finish the video, whichever is more —
         * then capped by whatever is left of the story.
         *
         * A short story still gets a short URL, which is what limits the value
         * of a leaked link. A 90-minute video cannot: a URL that dies 15
         * minutes in makes the video unfinishable, and a viewer who cannot
         * finish it cannot qualify for the reward.
         */
        'signed_url_ttl' => 900,
        'signed_url_slack' => 300, // headroom over the running time for pauses

        'purge_after_days' => 7,  // delete from Bunny once expired this long
        'max_caption_length' => 120,
    ],

    /*
    |--------------------------------------------------------------------------
    | Legal handbook
    |--------------------------------------------------------------------------
    |
    | Recorded against every acceptance, and the trigger for re-consent — the
    | client's kLegalVersion must match. Bumping this asks everyone to agree
    | again, so it moves only on a substantive change to the handbook.
    |
    */

    'legal_version' => env('NELO_LEGAL_VERSION', '1.1'),

    'legal_documents' => [
        'terms.user' => 'user',
        'privacy.user' => 'user',
        'terms.business' => 'business',
        'privacy.business' => 'business',
    ],

    /*
    |--------------------------------------------------------------------------
    | One-time password
    |--------------------------------------------------------------------------
    |
    | Every send costs money at Termii, so the limits here are a billing
    | control as much as a security one.
    |
    */

    'otp' => [
        // 4-6 only. Termii's WhatsApp OTP endpoint restricts the code it will
        // render into a template to 4-6 numeric characters, so a longer code
        // could never be delivered on the primary channel.
        'length' => 6,
        'ttl_seconds' => 600,      // 10 minutes
        'resend_cooldown_seconds' => 60,
        'max_attempts' => 5,       // then the challenge is locked
        'max_sends_per_hour' => 5, // per phone number
    ],

    /*
    |--------------------------------------------------------------------------
    | First administrator
    |--------------------------------------------------------------------------
    |
    | Read by AdminSeeder, which refuses to run in production. Kept here rather
    | than read from env() at the call site so the values survive a cached
    | config — env() returns null once config:cache has run, which would seed
    | an administrator with no email and no password.
    |
    */

    'admin' => [
        'email' => env('ADMIN_EMAIL', 'owner@nelo.app'),
        'name' => env('ADMIN_NAME', 'Nelo Owner'),
        'password' => env('ADMIN_PASSWORD', 'password'),
    ],

];
