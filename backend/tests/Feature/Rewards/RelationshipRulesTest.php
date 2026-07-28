<?php

declare(strict_types=1);

use App\Domain\Ledger\InsufficientFunds;
use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\BreakConnection;
use App\Domain\Rewards\ClearReward;
use App\Domain\Rewards\ConnectionBreak;
use App\Domain\Rewards\OpenReward;
use App\Domain\Rewards\RewardStatus;
use App\Domain\Rewards\SweepMaturedRewards;
use App\Jobs\ClearMaturedReward;
use App\Models\Business;
use App\Models\Connection;
use App\Models\Reward;
use App\Models\User;
use Illuminate\Support\Facades\Queue;

/**
 * The rules in `reference/relationship_rules.md`, one test group per rule.
 *
 * The Flutter side covers R1–R5 and R8 in `test/logic/reward_clearance_test.dart`.
 * This is the same list on the side that actually enforces it — the document
 * is explicit that the client cannot be trusted with money. A rule tested on
 * only one side is a rule you do not have.
 */
beforeEach(function () {
    $this->wallet = app(Wallet::class);
    $this->business = Business::factory()->create();
    $this->user = User::factory()->create();

    // A funded merchant, so holds are not failing for the wrong reason.
    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit($this->wallet->settlement(), naira(10_000)),
            Leg::credit($this->wallet->forBusiness($this->business), naira(10_000)),
        ],
        idempotencyKey: 'seed-topup',
    );

    $this->sync = function (?Business $business = null, ?User $user = null) {
        $connection = Connection::factory()->create([
            'business_id' => ($business ?? $this->business)->id,
            'user_id' => ($user ?? $this->user)->id,
            'synced_at' => now(),
        ]);

        return [$connection, app(OpenReward::class)($connection)];
    };

    $this->balanceOf = fn (User $user) => $this->wallet->forUser($user)->fresh()->balance();
    $this->merchantWallet = fn () => $this->wallet->forBusiness($this->business)->fresh()->balance();
    $this->heldByMerchant = fn () => $this->wallet->heldFor($this->business)->fresh()->balance();
});

describe('R1 — a confirmed sync credits nothing', function () {
    it('opens a pending reward and pays nobody', function () {
        [, $reward] = ($this->sync)();

        expect($reward->status)->toBe(RewardStatus::Pending)
            ->and(($this->balanceOf)($this->user))->toEqualMoney(naira(0));
    });

    it('reserves the price out of the merchant wallet instead of spending it', function () {
        ($this->sync)();

        // Committed, not paid: the merchant cannot spend it and the customer
        // has not earned it.
        expect(($this->merchantWallet)())->toEqualMoney(naira(9_964))
            ->and(($this->heldByMerchant)())->toEqualMoney(naira(36));
    });

    it('refuses the sync when the merchant cannot cover it', function () {
        $broke = Business::factory()->create();
        $connection = Connection::factory()->create(['business_id' => $broke->id]);

        expect(fn () => app(OpenReward::class)($connection))
            ->toThrow(InsufficientFunds::class);

        expect(Reward::count())->toBe(0);
    });
});

describe('R2 — breaking the connection forfeits the reward', function () {
    it('forfeits rather than postpones', function (ConnectionBreak $reason) {
        [$connection, $reward] = ($this->sync)();

        app(BreakConnection::class)($connection, $reason);

        expect($reward->fresh()->status)->toBe(RewardStatus::Forfeited)
            ->and($reward->fresh()->forfeit_reason)->toBe($reason);

        // Not merely delayed — the window closing changes nothing now.
        $this->travel(6)->days();
        app(ClearReward::class)($reward->fresh());

        expect($reward->fresh()->status)->toBe(RewardStatus::Forfeited)
            ->and(($this->balanceOf)($this->user))->toEqualMoney(naira(0));
    })->with([
        ConnectionBreak::CustomerUnsynced,
        ConnectionBreak::CustomerBlocked,
        ConnectionBreak::VerificationFailed,
    ]);

    it('returns the whole reserved amount to the merchant', function () {
        [$connection] = ($this->sync)();

        app(BreakConnection::class)($connection, ConnectionBreak::CustomerUnsynced);

        // Including the platform's ₦11: Nelo takes nothing from a connection
        // that did not hold.
        expect(($this->merchantWallet)())->toEqualMoney(naira(10_000))
            ->and(($this->heldByMerchant)())->toEqualMoney(naira(0))
            ->and($this->wallet->platformRevenue()->fresh()->balance())->toEqualMoney(naira(0));
    });
});

describe('R3 — a business dropping the customer still pays out', function () {
    it('leaves the reward pending when the business walks away', function () {
        [$connection, $reward] = ($this->sync)();

        app(BreakConnection::class)($connection, ConnectionBreak::BusinessRemoved);

        // Otherwise a business takes the connection, drops it on day four and
        // keeps its money.
        expect($connection->fresh()->status)->toBe(Connection::BROKEN)
            ->and($reward->fresh()->status)->toBe(RewardStatus::Pending);
    });

    it('clears it on the original date even though the connection is broken', function () {
        [$connection, $reward] = ($this->sync)();

        app(BreakConnection::class)($connection, ConnectionBreak::BusinessRemoved);

        $this->travel(config('nelo.clearance_days'))->days();
        app(ClearReward::class)($reward->fresh());

        expect($reward->fresh()->status)->toBe(RewardStatus::Cleared)
            ->and(($this->balanceOf)($this->user))->toEqualMoney(naira(25));
    });
});

describe('R4 — cleared money is never clawed back', function () {
    it('keeps the money when the customer unsyncs the next day', function () {
        [$connection, $reward] = ($this->sync)();

        $this->travel(config('nelo.clearance_days'))->days();
        app(ClearReward::class)($reward->fresh());

        $this->travel(1)->day();
        app(BreakConnection::class)($connection, ConnectionBreak::CustomerUnsynced);

        // Retroactive debits destroy trust faster than anything else we could
        // do. The window is the only enforcement point.
        expect($reward->fresh()->status)->toBe(RewardStatus::Cleared)
            ->and(($this->balanceOf)($this->user))->toEqualMoney(naira(25));
    });
});

describe('R5 — one reward per business, ever', function () {
    it('opens nothing on a second sync with the same business', function () {
        [$connection] = ($this->sync)();

        // Sync → unsync → re-sync reuses the one connection row for the pair,
        // and would otherwise farm the same business indefinitely.
        $second = app(OpenReward::class)($connection);

        expect($second)->toBeNull()
            ->and(Reward::count())->toBe(1);
    });

    it('holds even after a forfeit', function () {
        [$connection] = ($this->sync)();
        app(BreakConnection::class)($connection, ConnectionBreak::CustomerUnsynced);

        $second = app(OpenReward::class)($connection->fresh());

        expect($second)->toBeNull()
            ->and(Reward::count())->toBe(1)
            ->and(Reward::sole()->status)->toBe(RewardStatus::Forfeited);
    });

    it('does not stop a different business rewarding the same customer', function () {
        ($this->sync)();

        $other = Business::factory()->create();
        app(PostTransaction::class)(
            type: 'topup',
            legs: [
                Leg::debit($this->wallet->settlement(), naira(1_000)),
                Leg::credit($this->wallet->forBusiness($other), naira(1_000)),
            ],
            idempotencyKey: 'other-topup',
        );

        [, $second] = ($this->sync)($other);

        expect($second)->not->toBeNull()
            ->and(Reward::count())->toBe(2);
    });

    it('does not double-charge the merchant when the duplicate is refused', function () {
        [$connection] = ($this->sync)();
        app(OpenReward::class)($connection);

        expect(($this->heldByMerchant)())->toEqualMoney(naira(36));
    });
});

describe('R8 — pending balance is derived, never stored', function () {
    it('has no ledger account for pending money at all', function () {
        ($this->sync)();

        // Pending money is not money yet. There is nowhere for it to be
        // stored, so the balance card and the ledger cannot drift apart.
        expect(($this->balanceOf)($this->user))->toEqualMoney(naira(0));

        // Cast, as the production code does: MySQL returns SUM() as a string
        // and SQLite as an int, so an uncast comparison passes on one engine
        // and fails on the other.
        $pending = (int) Reward::where('user_id', $this->user->id)
            ->where('status', RewardStatus::Pending)
            ->sum('amount_kobo');

        expect($pending)->toBe(2_500);
    });
});

describe('R9 — the sweep runs on the wall clock, not on the app opening', function () {
    it('queues nothing before the window closes', function () {
        Queue::fake();
        ($this->sync)();

        $this->travelTo(now()->addDays(config('nelo.clearance_days'))->subMinute());

        expect(app(SweepMaturedRewards::class)())->toBe(0);
        Queue::assertNothingPushed();
    });

    it('queues the reward once the window closes, with nobody opening the app', function () {
        Queue::fake();
        [, $reward] = ($this->sync)();

        $this->travel(config('nelo.clearance_days'))->days();

        expect(app(SweepMaturedRewards::class)())->toBe(1);
        Queue::assertPushed(ClearMaturedReward::class,
            fn (ClearMaturedReward $job) => $job->rewardId === $reward->id);
    });

    it('does not queue a reward that was forfeited', function () {
        Queue::fake();
        [$connection] = ($this->sync)();

        app(BreakConnection::class)($connection, ConnectionBreak::CustomerUnsynced);
        $this->travel(config('nelo.clearance_days'))->days();

        expect(app(SweepMaturedRewards::class)())->toBe(0);
    });
});

describe('clearing pays exactly the split', function () {
    it('gives the customer ₦25 and the platform ₦11', function () {
        [, $reward] = ($this->sync)();

        $this->travel(config('nelo.clearance_days'))->days();

        expect(app(ClearReward::class)($reward->fresh()))->toBeTrue();

        expect(($this->balanceOf)($this->user))->toEqualMoney(naira(25))
            ->and($this->wallet->platformRevenue()->fresh()->balance())->toEqualMoney(naira(11))
            ->and(($this->heldByMerchant)())->toEqualMoney(naira(0));
    });

    it('refuses to clear early', function () {
        [, $reward] = ($this->sync)();

        $this->travelTo(now()->addDays(config('nelo.clearance_days'))->subMinute());

        expect(app(ClearReward::class)($reward->fresh()))->toBeFalse()
            ->and(($this->balanceOf)($this->user))->toEqualMoney(naira(0));
    });

    it('pays once even when cleared twice', function () {
        [, $reward] = ($this->sync)();
        $this->travel(config('nelo.clearance_days'))->days();

        expect(app(ClearReward::class)($reward->fresh()))->toBeTrue()
            ->and(app(ClearReward::class)($reward->fresh()))->toBeFalse();

        expect(($this->balanceOf)($this->user))->toEqualMoney(naira(25));
    });

    it('values the reward at the price when it was earned, not today', function () {
        [, $reward] = ($this->sync)();

        // Raising the price must not revalue rewards already in flight.
        config(['nelo.reward_kobo' => 5_000, 'nelo.sync_price_kobo' => 7_200]);

        $this->travel(config('nelo.clearance_days'))->days();
        app(ClearReward::class)($reward->fresh());

        expect(($this->balanceOf)($this->user))->toEqualMoney(naira(25));
    });
});

it('keeps the books sound through every path', function () {
    // One clears, one forfeits, one is dropped by the business.
    $users = User::factory()->count(3)->create();
    $connections = [];

    foreach ($users as $user) {
        [$connection] = ($this->sync)(null, $user);
        $connections[] = $connection;
    }

    app(BreakConnection::class)($connections[1], ConnectionBreak::CustomerUnsynced);
    app(BreakConnection::class)($connections[2], ConnectionBreak::BusinessRemoved);

    $this->travel(config('nelo.clearance_days'))->days();
    app(SweepMaturedRewards::class)();

    $report = app(ReconcileLedger::class)();

    expect($report->isSound())->toBeTrue($report->summary());

    // Two paid (the held one and the business-dropped one), one forfeited.
    expect(($this->balanceOf)($users[0]))->toEqualMoney(naira(25))
        ->and(($this->balanceOf)($users[1]))->toEqualMoney(naira(0))
        ->and(($this->balanceOf)($users[2]))->toEqualMoney(naira(25))
        ->and($this->wallet->platformRevenue()->fresh()->balance())->toEqualMoney(naira(22));
});
