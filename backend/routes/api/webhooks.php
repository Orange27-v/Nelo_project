<?php

declare(strict_types=1);

/*
|--------------------------------------------------------------------------
| Webhooks
|--------------------------------------------------------------------------
|
| Called by Paystack and Bunny, which authenticate by signature rather than by
| token. Each handler verifies the signature over the RAW body before it looks
| at anything else, and queues the work rather than doing it in the request.
|
*/

use App\Http\Controllers\Api\V1\Webhooks\BunnyWebhookController;
use App\Http\Controllers\Api\V1\Webhooks\CloudflareWebhookController;
use App\Http\Controllers\Api\V1\Webhooks\PaystackWebhookController;

Route::post('paystack', PaystackWebhookController::class);
Route::post('bunny', BunnyWebhookController::class);
Route::post('cloudflare', CloudflareWebhookController::class);
Route::post('cloudflare/stream', CloudflareWebhookController::class);
