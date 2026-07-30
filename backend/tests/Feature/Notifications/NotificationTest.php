<?php

declare(strict_types=1);

use App\Models\PushToken;
use App\Models\User;
use App\Notifications\Events\RewardCleared;
use App\Notifications\Events\RewardForfeited;
use App\Notifications\Events\WalletLow;
use App\Notifications\FcmChannel;
use App\Notifications\NeloDatabaseChannel;
use App\Support\Money;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->customer = User::factory()->create([
        'notification_permission' => true,
    ]);
});

it('files a notification against the profile it belongs to', function () {
    $this->customer->notify(new RewardCleared('Emeka Fashions', naira(25)));

    // One account holds both profiles, so a merchant must never open their
    // dashboard to "your reward cleared".
    $this->assertDatabaseHas('notifications', [
        'notifiable_id' => $this->customer->id,
        'audience' => 'customer',
    ]);
});

it('files a merchant notification against the business side', function () {
    $this->customer->notify(new WalletLow(naira(36), 1));

    $this->assertDatabaseHas('notifications', [
        'notifiable_id' => $this->customer->id,
        'audience' => 'business',
    ]);
});

it('never pushes without a registered device', function () {
    $notification = new RewardCleared('Emeka Fashions', naira(25));

    // Permission alone is not enough — there has to be somewhere to send it.
    expect($notification->via($this->customer))
        ->toBe([NeloDatabaseChannel::class]);
});

it('never pushes when the person said no', function () {
    $this->customer->update(['notification_permission' => false]);

    PushToken::create([
        'user_id' => $this->customer->id,
        'token' => 'a-real-looking-token',
        'platform' => PushToken::ANDROID,
    ]);

    // A device that is registered but a person who declined: the inbox still
    // gets it, the phone does not buzz.
    expect((new RewardCleared('Emeka Fashions', naira(25)))->via($this->customer))
        ->toBe([NeloDatabaseChannel::class]);
});

it('pushes only when both permission and a device are present', function () {
    PushToken::create([
        'user_id' => $this->customer->id,
        'token' => 'a-real-looking-token',
        'platform' => PushToken::ANDROID,
    ]);

    expect((new RewardCleared('Emeka Fashions', naira(25)))->via($this->customer))
        ->toBe([NeloDatabaseChannel::class, FcmChannel::class]);
});

it('files a forfeit but does not interrupt anyone with it', function () {
    PushToken::create([
        'user_id' => $this->customer->id,
        'token' => 'a-real-looking-token',
        'platform' => PushToken::ANDROID,
    ]);

    $notification = new RewardForfeited('Emeka Fashions', naira(25));

    // It is almost always the direct result of something they just did.
    // Interrupting somebody to say their own action had its stated
    // consequence reads as a scolding — so it waits in the inbox.
    expect($notification->isPushWorthy())->toBeFalse()
        ->and($notification->via($this->customer))->toBe([NeloDatabaseChannel::class]);
});

it('gives every notification somewhere to go', function () {
    $notifications = [
        new RewardCleared('Emeka Fashions', naira(25)),
        new RewardForfeited('Emeka Fashions', naira(25)),
        new WalletLow(naira(36), 1),
    ];

    // A notification with no route is one somebody reads and then has to hunt
    // for. The abstract makes it required; this proves nobody returned ''.
    foreach ($notifications as $notification) {
        expect($notification->route())->not->toBeEmpty()
            ->and($notification->title())->not->toBeEmpty()
            ->and($notification->body())->not->toBeEmpty();
    }
});

describe('the inbox', function () {
    it('shows only the profile that is signed in', function () {
        $this->customer->notify(new RewardCleared('Emeka Fashions', naira(25)));
        $this->customer->notify(new WalletLow(naira(36), 1));

        Sanctum::actingAs($this->customer, ['profile:customer']);

        $titles = $this->getJson('/api/v1/notifications')->assertOk()
            ->json('data.*.title');

        expect($titles)->toHaveCount(1)
            ->and($titles[0])->toContain('yours');
    });

    it('counts unread for that profile only', function () {
        $this->customer->notify(new RewardCleared('Emeka Fashions', naira(25)));
        $this->customer->notify(new WalletLow(naira(36), 1));

        Sanctum::actingAs($this->customer, ['profile:business']);

        expect($this->getJson('/api/v1/notifications/unread-count')->json('unread'))
            ->toBe(1);
    });

    it('will not let one profile mark the other profile read', function () {
        $this->customer->notify(new WalletLow(naira(36), 1));

        $id = $this->customer->notifications()->sole()->id;

        Sanctum::actingAs($this->customer, ['profile:customer']);

        $this->postJson("/api/v1/notifications/{$id}/read")->assertNoContent();

        // Scoped, so a business notification is invisible to a customer token
        // — including for writes.
        expect($this->customer->notifications()->sole()->read_at)->toBeNull();
    });

    it('will not let one account mark another account read', function () {
        $other = User::factory()->create();
        $other->notify(new RewardCleared('Emeka Fashions', naira(25)));

        $id = $other->notifications()->sole()->id;

        Sanctum::actingAs($this->customer, ['profile:customer']);

        $this->postJson("/api/v1/notifications/{$id}/read")->assertNoContent();

        expect($other->notifications()->sole()->read_at)->toBeNull();
    });
});

describe('push tokens', function () {
    beforeEach(fn () => Sanctum::actingAs($this->customer, ['profile:customer']));

    it('registers a device', function () {
        $this->postJson('/api/v1/push-tokens', [
            'token' => 'fcm-token-value',
            'platform' => 'android',
            'device_name' => 'Pixel 7',
        ])->assertCreated();

        $this->assertDatabaseHas('push_tokens', [
            'user_id' => $this->customer->id,
            'token' => 'fcm-token-value',
        ]);
    });

    it('moves a token to whoever signed in last', function () {
        $previous = User::factory()->create();

        PushToken::create([
            'user_id' => $previous->id,
            'token' => 'shared-device-token',
            'platform' => PushToken::ANDROID,
        ]);

        $this->postJson('/api/v1/push-tokens', [
            'token' => 'shared-device-token',
            'platform' => 'android',
        ])->assertCreated();

        // A shared phone must not keep sending the first person's
        // notifications to the second.
        expect(PushToken::where('token', 'shared-device-token')->sole()->user_id)
            ->toBe($this->customer->id);
    });

    it('forgets a device on sign-out', function () {
        PushToken::create([
            'user_id' => $this->customer->id,
            'token' => 'fcm-token-value',
            'platform' => PushToken::ANDROID,
        ]);

        $this->deleteJson('/api/v1/push-tokens', ['token' => 'fcm-token-value'])
            ->assertNoContent();

        $this->assertDatabaseMissing('push_tokens', ['token' => 'fcm-token-value']);
    });

    it('refuses a platform it cannot send to', function () {
        $this->postJson('/api/v1/push-tokens', [
            'token' => 'fcm-token-value',
            'platform' => 'blackberry',
        ])->assertStatus(422);
    });
});

it('warns a merchant before the wallet runs out, not after', function () {
    $balance = Money::fromKobo(2 * (int) config('nelo.sync_price_kobo'));

    $notification = new WalletLow($balance, 2);

    // Told they have run out, a merchant has already stopped reaching people.
    // The point is to prevent that rather than report it.
    expect($notification->title())->toContain('2 syncs left')
        ->and($notification->isPushWorthy())->toBeTrue();
});

it('says plainly when a merchant can no longer sync at all', function () {
    expect((new WalletLow(Money::zero(), 0))->title())
        ->toBe('You cannot sync with anyone');
});
