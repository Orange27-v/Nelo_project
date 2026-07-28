<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\ClearReward;
use App\Domain\Rewards\RewardStatus;
use App\Models\Business;
use App\Models\Connection;
use App\Models\ConnectionFlag;
use App\Models\Interest;
use App\Models\Reward;
use App\Models\SyncRequest;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    $this->fashion = Interest::factory()->create(['slug' => 'fashion', 'name' => 'Fashion']);
    $this->food = Interest::factory()->create(['slug' => 'food', 'name' => 'Food']);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create(['user_id' => $this->merchantUser->id]);
    $this->business->targetInterests()->attach($this->fashion);

    $this->customer = User::factory()->create();
    $this->customer->interests()->attach($this->fashion);

    $wallet = app(Wallet::class);
    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit($wallet->settlement(), naira(1_000)),
            Leg::credit($wallet->forBusiness($this->business), naira(1_000)),
        ],
        idempotencyKey: 'seed',
    );

    $this->wallet = $wallet;
    $this->asMerchant = fn () => Sanctum::actingAs($this->merchantUser, ['profile:business']);
    $this->asCustomer = fn () => Sanctum::actingAs($this->customer, ['profile:customer']);
});

describe('the consent boundary', function () {
    it('hides a customer who did not choose the merchant category', function () {
        $this->customer->interests()->sync([$this->food->id]);

        ($this->asMerchant)();

        $this->getJson('/api/v1/business/leads')->assertJsonCount(0, 'data');
    });

    it('refuses a request to someone outside those categories', function () {
        $this->customer->interests()->sync([$this->food->id]);

        ($this->asMerchant)();

        // Refused even by id: the boundary is not a search filter that could
        // be skipped by knowing who you want.
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]])
            ->assertStatus(422)
            ->assertJsonPath('skipped.0.reason', 'outside_chosen_categories');

        expect(SyncRequest::count())->toBe(0);
    });

    it('hides a customer who turned syncing off', function (string $state) {
        $this->customer->update([$state => $state === 'allow_syncing' ? false : true]);

        ($this->asMerchant)();

        $this->getJson('/api/v1/business/leads')->assertJsonCount(0, 'data');
    })->with(['allow_syncing', 'pause_earnings']);

    it('hides a customer whose device cannot complete a sync', function () {
        // Without the contacts permission the merchant would be paying to
        // reach someone who physically cannot accept.
        $this->customer->update(['contact_permission' => false]);

        ($this->asMerchant)();

        $this->getJson('/api/v1/business/leads')->assertJsonCount(0, 'data');
    });

    it('shows a customer only businesses in the categories they chose', function () {
        $other = Business::factory()->create();
        $other->targetInterests()->attach($this->food);

        ($this->asCustomer)();

        $this->getJson('/api/v1/customer/discover')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $this->business->id);
    });
});

describe('asking', function () {
    it('charges nothing and discloses nothing', function () {
        ($this->asMerchant)();

        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]])
            ->assertCreated()
            ->assertJsonPath('sent', 1);

        // A request is not a connection.
        expect(Reward::count())->toBe(0)
            ->and($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(1_000));
    });

    it('does not stack up when a merchant asks twice', function () {
        ($this->asMerchant)();

        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

        expect(SyncRequest::count())->toBe(1);
    });

    it('drops someone already asked out of later searches', function () {
        ($this->asMerchant)();
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

        $this->getJson('/api/v1/business/leads')->assertJsonCount(0, 'data');
    });

    it('reports per-customer failures rather than sinking the batch', function () {
        $reachable = User::factory()->create();
        $reachable->interests()->attach($this->fashion);

        $unreachable = User::factory()->unreachable()->create();
        $unreachable->interests()->attach($this->fashion);

        ($this->asMerchant)();

        $this->postJson('/api/v1/business/leads/sync', [
            'user_ids' => [$reachable->id, $unreachable->id],
        ])
            ->assertCreated()
            ->assertJsonPath('sent', 1)
            ->assertJsonPath('skipped.0.user_id', $unreachable->id)
            ->assertJsonPath('skipped.0.reason', 'customer_not_reachable');
    });
});

describe('answering', function () {
    beforeEach(function () {
        ($this->asMerchant)();
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);
        $this->request = SyncRequest::sole();
    });

    it('opens the connection and reserves the money on accept', function () {
        ($this->asCustomer)();

        $this->postJson("/api/v1/customer/syncs/requests/{$this->request->id}/accept")
            ->assertOk()
            ->assertJsonPath('status', 'active')
            ->assertJsonPath('reward.status', 'pending');

        // R1: reserved, not paid.
        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(964))
            ->and($this->wallet->forUser($this->customer)->fresh()->balance())
            ->toEqualMoney(naira(0));
    });

    it('costs nothing on decline', function () {
        ($this->asCustomer)();

        $this->postJson("/api/v1/customer/syncs/requests/{$this->request->id}/decline")
            ->assertNoContent();

        expect(Connection::count())->toBe(0)
            ->and(Reward::count())->toBe(0)
            ->and($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(1_000));
    });

    it('cannot be answered twice', function () {
        ($this->asCustomer)();

        $this->postJson("/api/v1/customer/syncs/requests/{$this->request->id}/accept")->assertOk();

        $this->postJson("/api/v1/customer/syncs/requests/{$this->request->id}/accept")
            ->assertStatus(409)
            ->assertJsonPath('error', 'request_not_pending');

        expect(Reward::count())->toBe(1);
    });

    it('cannot be answered by someone else', function () {
        Sanctum::actingAs(User::factory()->create(), ['profile:customer']);

        $this->postJson("/api/v1/customer/syncs/requests/{$this->request->id}/accept")
            ->assertForbidden()
            ->assertJsonPath('error', 'not_yours');
    });
});

describe('R6 — the cost is stated before the tap', function () {
    beforeEach(function () {
        ($this->asMerchant)();
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);
        ($this->asCustomer)();
        $this->postJson('/api/v1/customer/syncs/requests/'.SyncRequest::sole()->id.'/accept');
        $this->connection = Connection::sole();
    });

    it('names the amount that would be given up, before it is', function () {
        // The confirmation sheet reads its number from here, so the warning
        // and the consequence cannot disagree.
        $this->getJson("/api/v1/customer/syncs/connections/{$this->connection->id}/unsync-preview")
            ->assertOk()
            ->assertJsonPath('forfeits_reward', true)
            ->assertJsonPath('amount_kobo', (int) config('nelo.reward_kobo'))
            ->assertJsonPath('days_remaining', config('nelo.clearance_days'));
    });

    it('says there is nothing to lose once the reward has cleared', function () {
        $this->travel(config('nelo.clearance_days'))->days();
        app(ClearReward::class)(Reward::sole());

        $this->getJson("/api/v1/customer/syncs/connections/{$this->connection->id}/unsync-preview")
            ->assertJsonPath('forfeits_reward', false)
            ->assertJsonPath('amount_kobo', 0);
    });

    it('forfeits when the customer goes through with it', function () {
        $this->postJson("/api/v1/customer/syncs/connections/{$this->connection->id}/unsync")
            ->assertOk()
            ->assertJsonPath('status', 'broken');

        expect(Reward::sole()->status)->toBe(RewardStatus::Forfeited)
            ->and($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(1_000));
    });
});

describe('R3 — a merchant dropping a customer', function () {
    it('breaks the connection but leaves the reward standing', function () {
        ($this->asMerchant)();
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

        ($this->asCustomer)();
        $this->postJson('/api/v1/customer/syncs/requests/'.SyncRequest::sole()->id.'/accept');

        ($this->asMerchant)();
        $this->postJson('/api/v1/business/syncs/connections/'.Connection::sole()->id.'/remove')
            ->assertOk()
            ->assertJsonPath('status', 'broken');

        // Otherwise a merchant takes the connection, drops it on day four and
        // keeps its money.
        expect(Reward::sole()->status)->toBe(RewardStatus::Pending);
    });
});

describe('flagging', function () {
    it('opens a report without touching the money', function () {
        ($this->asMerchant)();
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);

        ($this->asCustomer)();
        $this->postJson('/api/v1/customer/syncs/requests/'.SyncRequest::sole()->id.'/accept');

        $connection = Connection::sole();

        $this->postJson("/api/v1/customer/syncs/connections/{$connection->id}/flag", [
            'reason' => 'spam',
            'detail' => 'Messaged me forty times.',
        ])->assertAccepted();

        // An automatic forfeit on report would make "flag them" a way to claw
        // money back. A human decides.
        expect(ConnectionFlag::sole()->status)->toBe(ConnectionFlag::OPEN)
            ->and($connection->fresh()->isActive())->toBeTrue()
            ->and(Reward::sole()->status)->toBe(RewardStatus::Pending);
    });

    it('refuses a reason that is not on the list', function () {
        ($this->asMerchant)();
        $this->postJson('/api/v1/business/leads/sync', ['user_ids' => [$this->customer->id]]);
        ($this->asCustomer)();
        $this->postJson('/api/v1/customer/syncs/requests/'.SyncRequest::sole()->id.'/accept');

        $this->postJson('/api/v1/customer/syncs/connections/'.Connection::sole()->id.'/flag', [
            'reason' => 'i just do not like them',
        ])->assertStatus(422);
    });
});

describe('profile separation', function () {
    it('keeps a customer token out of the lead search', function () {
        ($this->asCustomer)();

        $this->getJson('/api/v1/business/leads')->assertForbidden();
    });

    it('keeps a business token out of the customer syncs', function () {
        ($this->asMerchant)();

        $this->getJson('/api/v1/customer/syncs/connections')->assertForbidden();
    });
});
