<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Stories\ExpireStories;
use App\Domain\Stories\PurgeExpiredMedia;
use App\Models\Business;
use App\Models\Interest;
use App\Models\Story;
use App\Models\StoryReaction;
use App\Models\StoryView;
use App\Models\User;
use App\Models\ViewRate;
use App\Models\WebhookEvent;
use App\Services\Media\MediaException;
use App\Services\Media\SignedMediaUrl;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    config([
        'services.cloudflare.stream.account_id' => null,
        'services.bunny.stream.library_id' => '12345',
        'services.bunny.stream.api_key' => 'stream-key',
        'services.bunny.stream.cdn_hostname' => 'vz-test.b-cdn.net',
        'services.bunny.pull_zone' => 'nelo.b-cdn.net',
        'services.bunny.token_auth_key' => 'token-key',
        'services.bunny.webhook_secret' => 'hook-secret',
    ]);

    $this->interest = Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion']);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchantUser->id]);
    $this->business->targetInterests()->attach($this->interest);

    $this->customer = User::factory()->create();
    $this->customer->interests()->attach($this->interest);

    $this->asMerchant = fn () => Sanctum::actingAs($this->merchantUser, ['profile:business']);
    $this->asCustomer = fn () => Sanctum::actingAs($this->customer, ['profile:customer']);

    // Posting now costs money, so an unfunded merchant is turned away at the
    // door. Fund them here, or every upload test fails for the wrong reason.
    $this->fund = function (Business $business, int $naira = 10_000) {
        app(PostTransaction::class)(
            type: 'topup',
            legs: [
                Leg::debit(app(Wallet::class)->settlement(), naira($naira)),
                Leg::credit(app(Wallet::class)->forBusiness($business), naira($naira)),
            ],
            idempotencyKey: "seed-topup-{$business->id}",
        );
    };

    ($this->fund)($this->business);
});

describe('uploading a video', function () {
    it('hands the device a TUS endpoint and a scoped signature', function () {
        Http::fake(['*video.bunnycdn.com/library/*' => Http::response(['guid' => 'vid-abc-123'])]);

        ($this->asMerchant)();

        $response = $this->postJson('/api/v1/business/stories/upload-intent', [
            'caption' => 'New collection',
        ]);

        $response->assertCreated()
            ->assertJsonPath('upload.video_id', 'vid-abc-123')
            ->assertJsonPath('upload.tus_endpoint', 'https://video.bunnycdn.com/tusupload')
            ->assertJsonPath('status', Story::UPLOADING);

        // The library key must never reach the client — only a hash scoped to
        // this one video for a few minutes.
        expect($response->getContent())->not->toContain('stream-key');

        $expiry = $response->json('upload.expires_at');
        expect($response->json('upload.signature'))
            ->toBe(hash('sha256', '12345stream-key'.$expiry.'vid-abc-123'));
    });

    it('is not playable until Bunny says the encode finished', function () {
        Http::fake(['*video.bunnycdn.com/library/*' => Http::response(['guid' => 'vid-abc-123'])]);

        ($this->asMerchant)();
        $this->postJson('/api/v1/business/stories/upload-intent', []);

        expect(Story::sole()->isPlayable())->toBeFalse();

        ($this->asCustomer)();
        $this->getJson('/api/v1/customer/stories')->assertJsonCount(0, 'data');
    });
});

describe('the encode webhook', function () {
    beforeEach(function () {
        // Publishing now asks Bunny how long the encode ran, because that
        // length is what a qualifying watch is measured against. Faked here so
        // the suite makes no outbound calls.
        //
        // Read through a property rather than restubbed per test: Http matches
        // the first stub registered, so a second fake() in a test body would be
        // ignored rather than override this one.
        $this->encodedLength = 42;

        Http::preventStrayRequests();
        Http::fake([
            '*video.bunnycdn.com/library/*' => fn () => Http::response([
                'length' => $this->encodedLength,
            ]),
        ]);

        $this->story = Story::factory()->create(['bunny_video_id' => 'vid-abc-123']);
    });

    it('records the running time the encoder reports, not the one the device claimed', function () {
        $this->postJson('/webhooks/bunny?secret=hook-secret', [
            'VideoGuid' => 'vid-abc-123',
            'Status' => 3,
        ])->assertOk();

        // The column default is 5 seconds. Left at that, a 90-minute video
        // would pay out on a glance.
        expect($this->story->fresh()->duration_seconds)->toBe(42);
    });

    it('keeps a story open at least as long as its own video runs', function () {
        config(['nelo.stories.lifetimes.free' => 60]);
        $this->encodedLength = 90;

        $this->postJson('/webhooks/bunny?secret=hook-secret', [
            'VideoGuid' => 'vid-abc-123',
            'Status' => 3,
        ])->assertOk();

        // The free tier was configured for 60s; this video runs 90 seconds. A window
        // shorter than the video is one nobody can watch to the end.
        expect($this->story->fresh()->expires_at->timestamp)
            ->toBe(now()->addSeconds(90)->timestamp);
    });

    it('rejects a video longer than the limit', function () {
        $this->encodedLength = (int) config('nelo.stories.max_duration_seconds') + 1;

        $this->postJson('/webhooks/bunny?secret=hook-secret', [
            'VideoGuid' => 'vid-abc-123',
            'Status' => 3,
        ])->assertOk();

        // The upload goes straight to Bunny over TUS, so this is the only
        // place the length can be enforced at all.
        expect($this->story->fresh()->status)->toBe(Story::REJECTED);
    });

    it('refuses a call without the shared secret', function () {
        $this->postJson('/webhooks/bunny', ['VideoGuid' => 'vid-abc-123', 'Status' => 3])
            ->assertStatus(401);

        expect($this->story->fresh()->status)->toBe(Story::UPLOADING);
    });

    it('starts the clock when encoding finishes, not when the upload began', function () {
        // A merchant whose video took four minutes to encode should not lose
        // four minutes of the hour they paid for.
        $this->travel(4)->minutes();

        $this->postJson('/webhooks/bunny?secret=hook-secret', [
            'VideoGuid' => 'vid-abc-123',
            'Status' => 3,
        ])->assertOk();

        $story = $this->story->fresh();

        expect($story->status)->toBe(Story::READY)
            ->and($story->expires_at->timestamp)
            ->toBe(now()->addSeconds(config('nelo.stories.lifetimes.free'))->timestamp);
    });

    it('marks a failed encode rejected', function () {
        $this->postJson('/webhooks/bunny?secret=hook-secret', [
            'VideoGuid' => 'vid-abc-123',
            'Status' => 5,
        ])->assertOk();

        expect($this->story->fresh()->status)->toBe(Story::REJECTED);
    });

    it('drops a redelivery of the same status', function () {
        $payload = ['VideoGuid' => 'vid-abc-123', 'Status' => 3];

        $this->postJson('/webhooks/bunny?secret=hook-secret', $payload)->assertOk();
        $this->postJson('/webhooks/bunny?secret=hook-secret', $payload)
            ->assertOk()
            ->assertJsonPath('status', 'duplicate');

        expect(WebhookEvent::where('provider', 'bunny')->count())->toBe(1);
    });

    it('acknowledges an unknown video rather than looping', function () {
        $this->postJson('/webhooks/bunny?secret=hook-secret', [
            'VideoGuid' => 'not-ours',
            'Status' => 3,
        ])->assertOk()->assertJsonPath('status', 'unknown');
    });
});

describe('moderation gates the feed', function () {
    it('hides a story that has not been approved', function () {
        Story::factory()->live()->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_PENDING,
        ]);

        ($this->asCustomer)();

        // User-generated video in a paid marketplace does not reach customers
        // before a human has looked at it.
        $this->getJson('/api/v1/customer/stories')->assertJsonCount(0, 'data');
    });

    it('shows it once approved', function () {
        Story::factory()->live()->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
        ]);

        ($this->asCustomer)();

        $this->getJson('/api/v1/customer/stories')->assertJsonCount(1, 'data');
    });
});

describe('the feed honours the same consent boundary as Discover', function () {
    it('hides a business outside the customer\'s categories', function () {
        $other = Business::factory()->create();
        $other->targetInterests()->attach(Interest::factory()->create(['slug' => 'food']));

        Story::factory()->live()->create([
            'business_id' => $other->id,
            'moderation_status' => Story::MODERATION_APPROVED,
        ]);

        ($this->asCustomer)();

        // A story is not a way around the boundary.
        $this->getJson('/api/v1/customer/stories')->assertJsonCount(0, 'data');
    });
});

describe('signed URLs expire with the story', function () {
    it('never signs for longer than the story has left', function () {
        $story = Story::factory()->live()->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            // Two minutes left, which is less than the 15-minute cap.
            'expires_at' => now()->addMinutes(2),
        ]);

        $url = app(SignedMediaUrl::class)->forStory($story, '/vid/playlist.m3u8');

        parse_str(parse_url($url, PHP_URL_QUERY), $query);

        expect((int) $query['expires'])->toBeLessThanOrEqual(now()->addMinutes(2)->timestamp);
    });

    it('caps a long story\'s URL well below its own life', function () {
        $story = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
        ]);

        $url = app(SignedMediaUrl::class)->forStory($story, '/vid/playlist.m3u8');
        parse_str(parse_url($url, PHP_URL_QUERY), $query);

        // A 24-hour story does not need a 24-hour URL. A shorter one limits
        // what a leaked link is worth; the app just asks again.
        expect((int) $query['expires'])
            ->toBeLessThanOrEqual(now()->addSeconds(config('nelo.stories.signed_url_ttl'))->timestamp);
    });

    it('cannot sign a story that has already ended', function () {
        $story = Story::factory()->expired()->create(['business_id' => $this->business->id]);

        // This is what makes a one-hour story genuinely one hour, rather than
        // one hour of being listed.
        expect(fn () => app(SignedMediaUrl::class)->forStory($story, '/vid/playlist.m3u8'))
            ->toThrow(MediaException::class);
    });

    it('refuses to serve an ended story at all', function () {
        $story = Story::factory()->expired()->create(['business_id' => $this->business->id]);

        ($this->asCustomer)();

        $this->getJson("/api/v1/customer/stories/{$story->id}")->assertStatus(410);
    });

    it('produces a token Bunny would accept', function () {
        $expires = now()->addMinutes(5);
        $url = app(SignedMediaUrl::class)->sign('/vid/playlist.m3u8', $expires);

        parse_str(parse_url($url, PHP_URL_QUERY), $query);

        $expected = rtrim(strtr(base64_encode(
            hash('sha256', 'token-key/vid/playlist.m3u8'.$expires->timestamp, true)
        ), '+/', '-_'), '=');

        expect($query['token'])->toBe($expected)
            ->and(parse_url($url, PHP_URL_HOST))->toBe('nelo.b-cdn.net');
    });
});

describe('views, reactions and shares', function () {
    beforeEach(function () {
        $this->story = Story::factory()->live()->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
        ]);

        ($this->asCustomer)();
    });

    it('counts one view per person, however often they open it', function () {
        $this->getJson("/api/v1/customer/stories/{$this->story->id}")->assertOk();
        $this->getJson("/api/v1/customer/stories/{$this->story->id}")->assertOk();

        // A merchant paying for reach needs people, not scroll bounces.
        expect(StoryView::count())->toBe(1)
            ->and($this->story->fresh()->view_count)->toBe(1);
    });

    it('replaces a reaction rather than stacking them', function () {
        $this->postJson("/api/v1/customer/stories/{$this->story->id}/react", ['emoji' => '🔥'])
            ->assertAccepted();
        $this->postJson("/api/v1/customer/stories/{$this->story->id}/react", ['emoji' => '😍'])
            ->assertAccepted();

        expect(StoryReaction::count())->toBe(1)
            ->and(StoryReaction::sole()->emoji)->toBe('😍')
            ->and($this->story->fresh()->reaction_count)->toBe(1);
    });

    it('counts shares', function () {
        $this->postJson("/api/v1/customer/stories/{$this->story->id}/share")->assertAccepted();

        expect($this->story->fresh()->share_count)->toBe(1);
    });

    it('refuses a reaction to a story that has ended', function () {
        $this->story->forceFill(['expires_at' => now()->subMinute()])->save();

        $this->postJson("/api/v1/customer/stories/{$this->story->id}/react", ['emoji' => '🔥'])
            ->assertStatus(410);
    });
});

describe('expiry', function () {
    it('retires stories whose window has closed', function () {
        Story::factory()->expired()->create(['business_id' => $this->business->id]);
        Story::factory()->live()->create(['business_id' => $this->business->id]);

        expect(app(ExpireStories::class)())->toBe(1)
            ->and(Story::where('status', Story::EXPIRED)->count())->toBe(1);
    });

    it('gives a paid tier the longer window it paid for', function () {
        $free = Story::factory()->live('free')->create(['business_id' => $this->business->id]);
        $pro = Story::factory()->live('pro')->create(['business_id' => $this->business->id]);

        expect($free->published_at->diffInSeconds($free->expires_at))
            ->toEqualWithDelta(config('nelo.stories.lifetimes.free'), 2)
            ->and($pro->published_at->diffInSeconds($pro->expires_at))
            ->toEqualWithDelta(config('nelo.stories.lifetimes.pro'), 2);
    });
});

describe('purging media', function () {
    it('deletes the media of a story that ended long ago, and keeps the row', function () {
        Http::preventStrayRequests();
        Http::fake(['*video.bunnycdn.com/library/*' => Http::response([])]);

        $story = Story::factory()->expired()->create([
            'business_id' => $this->business->id,
            'expires_at' => now()->subDays(config('nelo.stories.purge_after_days') + 1),
        ]);

        expect(app(PurgeExpiredMedia::class)())->toBe(1);

        // The file goes; the record of what was posted has to survive it.
        expect($story->fresh())->not->toBeNull()
            ->and($story->fresh()->purged_at)->not->toBeNull();
    });

    it('leaves a story that is still inside the window alone', function () {
        Http::preventStrayRequests();

        Story::factory()->expired()->create(['business_id' => $this->business->id]);

        expect(app(PurgeExpiredMedia::class)())->toBe(0);
    });
});

it('keeps a merchant out of another merchant\'s stories', function () {
    $story = Story::factory()->create();

    ($this->asMerchant)();

    $this->deleteJson("/api/v1/business/stories/{$story->id}")->assertForbidden();
});

describe('watch progress', function () {
    beforeEach(function () {
        config(['nelo.stories.max_duration_seconds' => 5_400]);

        $this->story = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'duration_seconds' => 5_400, // 90 minutes
        ]);

        ViewRate::create([
            'is_active' => true,
            'qualify_percent' => 50,
            'qualify_floor_seconds' => 3,
            'qualify_ceiling_seconds' => 300,
        ]);

        ($this->asCustomer)();
    });

    // The real sequence: opening the story starts the clock, heartbeats follow
    // as it plays. Skipping the open leaves nothing for the elapsed-time check
    // to measure against, and the very first heartbeat is clamped to the slack.
    $open = fn ($story) => test()->getJson("/api/v1/customer/stories/{$story->id}");

    $watch = fn ($story, int $seconds) => test()->postJson(
        "/api/v1/customer/stories/{$story->id}/watch",
        ['watched_seconds' => $seconds],
    );

    it('qualifies a ninety-minute video at five minutes, not forty-five', function () use ($open, $watch) {
        $open($this->story)->assertOk();
        $this->travel(6)->minutes();

        $watch($this->story, 300)->assertStatus(202)->assertJsonPath('qualified', true);
    });

    it('does not qualify below the threshold', function () use ($open, $watch) {
        $open($this->story)->assertOk();
        $this->travel(6)->minutes();

        $watch($this->story, 299)->assertStatus(202)->assertJsonPath('qualified', false);
    });

    it('refuses more watch time than has actually elapsed', function () use ($open, $watch) {
        // The lazy forgery: open a story and immediately claim five minutes.
        $open($this->story)->assertOk();

        $watch($this->story, 300)
            ->assertStatus(202)
            ->assertJsonPath('qualified', false);

        expect(StoryView::first()->watched_seconds)->toBeLessThan(300);
    });

    it('refuses more watch time than the story contains', function () use ($open, $watch) {
        $short = Story::factory()->live('pro')->create([
            'business_id' => $this->business->id,
            'moderation_status' => Story::MODERATION_APPROVED,
            'duration_seconds' => 10,
        ]);

        $open($short)->assertOk();
        $this->travel(1)->hour();

        $watch($short, 5_000)->assertStatus(202);

        expect(StoryView::where('story_id', $short->id)->first()->watched_seconds)->toBe(10);
    });

    it('never takes watch time away when playback restarts', function () use ($open, $watch) {
        $open($this->story)->assertOk();
        $this->travel(6)->minutes();
        $watch($this->story, 300)->assertStatus(202);

        // A restart reports a small number again. That is not a reason to
        // un-earn what was already watched.
        $watch($this->story, 2)->assertStatus(202)->assertJsonPath('watched_seconds', 300);
    });

    it('qualifies once, however many heartbeats arrive', function () use ($open, $watch) {
        $open($this->story)->assertOk();
        $this->travel(6)->minutes();

        $watch($this->story, 300)->assertStatus(202);
        $qualifiedAt = StoryView::first()->qualified_at;

        $this->travel(1)->minute();
        $watch($this->story, 360)->assertStatus(202);

        expect(StoryView::first()->qualified_at->timestamp)->toBe($qualifiedAt->timestamp);
    });

    it('will not accept a heartbeat for a story that has ended', function () use ($watch) {
        $ended = Story::factory()->expired()->create(['business_id' => $this->business->id]);

        $watch($ended, 10)->assertStatus(410);
    });
});
