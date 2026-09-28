<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Stories\CreateUploadIntent;
use App\Domain\Stories\PublishStory;
use App\Models\Business;
use App\Models\Interest;
use App\Models\Story;
use App\Models\User;
use App\Models\WebhookEvent;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    config([
        'services.cloudflare.stream.account_id' => 'cf-account-123',
        'services.cloudflare.stream.api_token' => 'cf-token-abc',
        'services.cloudflare.stream.subdomain' => 'videodelivery.net',
        'services.cloudflare.stream.webhook_secret' => 'cf-secret-xyz',
    ]);

    $this->interest = Interest::factory()->create(['slug' => 'tech', 'name' => 'Technology']);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchantUser->id]);
    $this->business->targetInterests()->attach($this->interest);

    // Fund merchant
    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit(app(Wallet::class)->settlement(), naira(10_000)),
            Leg::credit(app(Wallet::class)->forBusiness($this->business), naira(10_000)),
        ],
        idempotencyKey: "seed-topup-cf-{$this->business->id}",
    );

    $this->asMerchant = fn () => Sanctum::actingAs($this->merchantUser, ['profile:business']);
});

describe('Cloudflare Stream Direct Creator Upload Intent', function () {
    it('creates direct creator upload intent via Cloudflare Stream', function () {
        Http::fake([
            '*api.cloudflare.com/client/v4/accounts/cf-account-123/stream/direct_upload' => Http::response([
                'result' => [
                    'uploadURL' => 'https://upload.videodelivery.net/tus/upload-token-123',
                    'uid' => 'cf-video-guid-456',
                ],
                'success' => true,
            ]),
        ]);

        ($this->asMerchant)();

        $response = $this->postJson('/api/v1/business/stories/upload-intent', [
            'caption' => 'Cloudflare stream video',
        ]);

        $response->assertCreated()
            ->assertJsonPath('upload.video_id', 'cf-video-guid-456')
            ->assertJsonPath('upload.upload_url', 'https://upload.videodelivery.net/tus/upload-token-123')
            ->assertJsonPath('status', Story::UPLOADING);

        $story = Story::sole();
        expect($story->bunny_video_id)->toBe('cf-video-guid-456');
    });
});

describe('Cloudflare Stream Webhook', function () {
    it('rejects webhooks with invalid or missing signature', function () {
        $response = $this->postJson('/webhooks/cloudflare/stream', [
            'uid' => 'cf-video-guid-456',
            'status' => ['state' => 'ready'],
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('error', 'invalid_signature');
    });

    it('processes valid signed webhook and publishes story when ready', function () {
        $story = Story::factory()->create([
            'business_id' => $this->business->id,
            'bunny_video_id' => 'cf-video-guid-456',
            'status' => Story::UPLOADING,
            'moderation_status' => Story::MODERATION_PENDING,
        ]);

        // Mock duration check on Cloudflare Stream
        Http::fake([
            '*api.cloudflare.com/client/v4/accounts/cf-account-123/stream/cf-video-guid-456' => Http::response([
                'result' => [
                    'duration' => 28.4,
                ],
                'success' => true,
            ]),
        ]);

        $payload = [
            'uid' => 'cf-video-guid-456',
            'status' => ['state' => 'ready'],
        ];
        $content = json_encode($payload, JSON_THROW_ON_ERROR);
        $time = time();
        $secret = 'cf-secret-xyz';
        $signature = hash_hmac('sha256', "{$time}.{$content}", $secret);
        $header = "time={$time},sig1={$signature}";

        $response = $this->call(
            'POST',
            '/webhooks/cloudflare/stream',
            [],
            [],
            [],
            [
                'HTTP_WEBHOOK_SIGNATURE' => $header,
                'CONTENT_TYPE' => 'application/json',
            ],
            $content
        );

        $response->assertOk()
            ->assertJsonPath('status', 'processed');

        $story->refresh();
        expect($story->status)->toBe(Story::READY)
            ->and($story->duration_seconds)->toBe(29)
            ->and(WebhookEvent::where('provider', 'cloudflare')->count())->toBe(1);
    });

    it('marks story rejected when Cloudflare encoding fails', function () {
        $story = Story::factory()->create([
            'business_id' => $this->business->id,
            'bunny_video_id' => 'cf-video-guid-789',
            'status' => Story::UPLOADING,
        ]);

        $payload = [
            'uid' => 'cf-video-guid-789',
            'status' => ['state' => 'error'],
        ];
        $content = json_encode($payload, JSON_THROW_ON_ERROR);
        $time = time();
        $secret = 'cf-secret-xyz';
        $signature = hash_hmac('sha256', "{$time}.{$content}", $secret);
        $header = "time={$time},sig1={$signature}";

        $response = $this->call(
            'POST',
            '/webhooks/cloudflare/stream',
            [],
            [],
            [],
            [
                'HTTP_WEBHOOK_SIGNATURE' => $header,
                'CONTENT_TYPE' => 'application/json',
            ],
            $content
        );

        $response->assertOk();

        $story->refresh();
        expect($story->status)->toBe(Story::REJECTED);
    });

    it('rejects a video longer than the 99s limit', function () {
        $story = Story::factory()->create([
            'business_id' => $this->business->id,
            'bunny_video_id' => 'cf-video-guid-long',
            'status' => Story::UPLOADING,
        ]);

        Http::fake([
            '*api.cloudflare.com/client/v4/accounts/cf-account-123/stream/cf-video-guid-long' => Http::response([
                'result' => [
                    'duration' => 100.0, // Over 99 seconds
                ],
                'success' => true,
            ]),
        ]);

        $payload = [
            'uid' => 'cf-video-guid-long',
            'status' => ['state' => 'ready'],
        ];
        $content = json_encode($payload, JSON_THROW_ON_ERROR);
        $time = time();
        $secret = 'cf-secret-xyz';
        $signature = hash_hmac('sha256', "{$time}.{$content}", $secret);
        $header = "time={$time},sig1={$signature}";

        $response = $this->call(
            'POST',
            '/webhooks/cloudflare/stream',
            [],
            [],
            [],
            [
                'HTTP_WEBHOOK_SIGNATURE' => $header,
                'CONTENT_TYPE' => 'application/json',
            ],
            $content
        );

        $response->assertOk();

        $story->refresh();
        expect($story->status)->toBe(Story::REJECTED)
            ->and($story->moderation_status)->toBe(Story::MODERATION_REJECTED);
    });

    it('drops a redelivery of the same status', function () {
        $story = Story::factory()->create([
            'business_id' => $this->business->id,
            'bunny_video_id' => 'cf-video-guid-dup',
            'status' => Story::UPLOADING,
        ]);

        Http::fake([
            '*api.cloudflare.com/client/v4/accounts/cf-account-123/stream/cf-video-guid-dup' => Http::response([
                'result' => ['duration' => 30.0],
                'success' => true,
            ]),
        ]);

        $payload = [
            'uid' => 'cf-video-guid-dup',
            'status' => ['state' => 'ready'],
        ];
        $content = json_encode($payload, JSON_THROW_ON_ERROR);
        $time = time();
        $secret = 'cf-secret-xyz';
        $signature = hash_hmac('sha256', "{$time}.{$content}", $secret);
        $header = "time={$time},sig1={$signature}";

        $headers = [
            'HTTP_WEBHOOK_SIGNATURE' => $header,
            'CONTENT_TYPE' => 'application/json',
        ];

        $this->call('POST', '/webhooks/cloudflare/stream', [], [], [], $headers, $content)->assertOk();
        $this->call('POST', '/webhooks/cloudflare/stream', [], [], [], $headers, $content)
            ->assertOk()
            ->assertJsonPath('status', 'duplicate');

        expect(WebhookEvent::where('provider', 'cloudflare')->count())->toBe(1);
    });

    it('acknowledges an unknown video without crashing', function () {
        $payload = [
            'uid' => 'unknown-video-guid',
            'status' => ['state' => 'ready'],
        ];
        $content = json_encode($payload, JSON_THROW_ON_ERROR);
        $time = time();
        $secret = 'cf-secret-xyz';
        $signature = hash_hmac('sha256', "{$time}.{$content}", $secret);
        $header = "time={$time},sig1={$signature}";

        $response = $this->call(
            'POST',
            '/webhooks/cloudflare/stream',
            [],
            [],
            [],
            [
                'HTTP_WEBHOOK_SIGNATURE' => $header,
                'CONTENT_TYPE' => 'application/json',
            ],
            $content
        );

        $response->assertOk()->assertJsonPath('status', 'unknown');
    });
});

describe('Cloudflare Stream Playback & Customer Delivery', function () {
    it('is not playable until Cloudflare webhook finishes', function () {
        Http::fake([
            '*api.cloudflare.com/client/v4/accounts/cf-account-123/stream/direct_upload' => Http::response([
                'result' => [
                    'uploadURL' => 'https://upload.videodelivery.net/tus/token',
                    'uid' => 'cf-not-ready',
                ],
                'success' => true,
            ]),
        ]);

        ($this->asMerchant)();
        $this->postJson('/api/v1/business/stories/upload-intent', []);

        $story = Story::where('bunny_video_id', 'cf-not-ready')->first();
        expect($story->isPlayable())->toBeFalse();

        $customer = User::factory()->create();
        $customer->interests()->attach($this->interest);
        Sanctum::actingAs($customer, ['profile:customer']);

        $this->getJson('/api/v1/customer/stories')->assertJsonCount(0, 'data');
    });

    it('delivers Cloudflare Stream manifest and thumbnail via videodelivery.net', function () {
        $customer = User::factory()->create();
        $customer->interests()->attach($this->interest);
        Sanctum::actingAs($customer, ['profile:customer']);

        $story = Story::factory()->live()->create([
            'business_id' => $this->business->id,
            'bunny_video_id' => 'cf-video-guid-playback',
            'kind' => Story::VIDEO,
            'moderation_status' => Story::MODERATION_APPROVED,
        ]);

        $response = $this->getJson("/api/v1/customer/stories/{$story->id}");
        $response->assertOk()
            ->assertJsonPath('media_url', 'https://videodelivery.net/cf-video-guid-playback/manifest/video.m3u8')
            ->assertJsonPath('thumbnail_url', 'https://videodelivery.net/cf-video-guid-playback/thumbnails/thumbnail.jpg');
    });
});
