<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Mailgun, Postmark, AWS and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

    /*
    |--------------------------------------------------------------------------
    | Paystack
    |--------------------------------------------------------------------------
    |
    | Business top-ups in, customer payouts out. Paystack is only a pipe — the
    | limits and the rules live in config/nelo.php and are enforced here before
    | anything is handed over.
    |
    */

    'paystack' => [
        'secret' => env('PAYSTACK_SECRET_KEY'),
        'public' => env('PAYSTACK_PUBLIC_KEY'),
        'base_url' => env('PAYSTACK_BASE_URL', 'https://api.paystack.co'),
    ],

    /*
    |--------------------------------------------------------------------------
    | OTP delivery — Termii
    |--------------------------------------------------------------------------
    |
    | 'driver' selects the OtpChannel binding. 'log' writes the code to the log
    | instead of spending money, and is the only sensible default outside
    | production.
    |
    | The base URL is per-account: Termii routes a request to the regulatory
    | region the account belongs to, and the correct host is shown on the
    | dashboard. There is no safe global default, so this must be set.
    |
    | 'whatsapp.enabled' exists because the WhatsApp OTP endpoint is NOT
    | switched on for a new Termii account — their support team has to enable
    | it. Leave it false until they confirm, or every signup pays the cost of
    | a failed WhatsApp attempt before falling back to SMS.
    |
    */

    'otp' => [
        'driver' => env('OTP_CHANNEL', 'log'),

        'termii' => [
            'key' => env('TERMII_API_KEY'),
            'base_url' => env('TERMII_BASE_URL', 'https://api.ng.termii.com'),

            'whatsapp' => [
                'enabled' => env('TERMII_WHATSAPP_ENABLED', false),
                // The WhatsApp device name registered with Termii, not an
                // alphanumeric sender ID.
                'sender_id' => env('TERMII_WHATSAPP_SENDER', 'Nelo'),
            ],

            // 3–11 alphanumeric characters, and it must be an approved
            // sender ID on the account or the send is rejected.
            'sms_sender_id' => env('TERMII_SMS_SENDER', 'Nelo'),
        ],
    ],

    /*
    |--------------------------------------------------------------------------
    | Bunny.net
    |--------------------------------------------------------------------------
    |
    | Stream for video, Storage for images, one token-authenticated pull zone
    | in front of both. Without Token Authentication enabled on the pull zone,
    | signed URLs are decorative and an expired story stays watchable forever.
    |
    */

    'bunny' => [
        'stream' => [
            'library_id' => env('BUNNY_STREAM_LIBRARY_ID'),
            'api_key' => env('BUNNY_STREAM_API_KEY'),
            'cdn_hostname' => env('BUNNY_STREAM_CDN_HOSTNAME'),
        ],

        'storage' => [
            'zone' => env('BUNNY_STORAGE_ZONE'),
            'password' => env('BUNNY_STORAGE_PASSWORD'),
            'region' => env('BUNNY_STORAGE_REGION'),
        ],

        'pull_zone' => env('BUNNY_PULL_ZONE_HOSTNAME'),
        'token_auth_key' => env('BUNNY_TOKEN_AUTH_KEY'),
        'webhook_secret' => env('BUNNY_WEBHOOK_SECRET'),
    ],

    /*
    |--------------------------------------------------------------------------
    | Cloudflare Stream
    |--------------------------------------------------------------------------
    |
    | Video transcoding, storage, and global edge delivery via Cloudflare Stream.
    | Handles direct creator TUS uploads and signed webhook notifications.
    |
    */
    'cloudflare' => [
        'stream' => [
            'account_id' => env('CLOUDFLARE_ACCOUNT_ID'),
            'api_token' => env('CLOUDFLARE_API_TOKEN'),
            'subdomain' => env('CLOUDFLARE_STREAM_SUBDOMAIN', 'videodelivery.net'),
            'webhook_secret' => env('CLOUDFLARE_WEBHOOK_SECRET'),
        ],
    ],

    /*
    |--------------------------------------------------------------------------
    | Firebase Cloud Messaging
    |--------------------------------------------------------------------------
    |
    | Push. Both may be absent — local and CI have no service account, and
    | notifications still have to reach the inbox there, so every code path
    | treats "not configured" as ordinary rather than as an error.
    |
    | The credentials path points OUTSIDE the repository. The file is a private
    | key: it is never committed and never logged.
    |
    */
    'fcm' => [
        'project_id' => env('FCM_PROJECT_ID'),
        'credentials' => env('FCM_CREDENTIALS'),
    ],

];
