<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\Wallet;
use App\Domain\Rewards\RewardStatus;
use App\Jobs\SendPayoutTransfer;
use App\Models\Admin;
use App\Models\BankAccount;
use App\Models\Business;
use App\Models\Connection;
use App\Models\ConnectionFlag;
use App\Models\ContactDisclosure;
use App\Models\Payout;
use App\Models\Reward;
use App\Models\Story;
use App\Models\User;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;
use Spatie\Activitylog\Models\Activity;

beforeEach(function () {
    $this->wallet = app(Wallet::class);
    $this->support = Admin::factory()->create();
    $this->finance = Admin::factory()->finance()->create();
    $this->owner = Admin::factory()->owner()->create();

    $this->credit = function (User $user, string $naira) {
        app(PostTransaction::class)(
            type: 'seed',
            legs: [
                Leg::debit($this->wallet->settlement(), naira($naira)),
                Leg::credit($this->wallet->forUser($user), naira($naira)),
            ],
            idempotencyKey: 'seed-'.$user->id.'-'.$naira,
        );
    };
});

describe('administrators are a separate species', function () {
    it('refuses a marketplace token however privileged it looks', function () {
        Sanctum::actingAs(User::factory()->create(), ['profile:business', 'profile:customer', '*']);

        // A different guard entirely: there is no shared column to get wrong,
        // and no phone number that can be compromised into an admin.
        $this->getJson('/api/v1/admin/flags')->assertUnauthorized();
    });

    it('refuses a disabled administrator', function () {
        $disabled = Admin::factory()->create(['disabled_at' => now()]);

        Sanctum::actingAs($disabled, ['*'], 'admin');

        $this->getJson('/api/v1/admin/flags')->assertForbidden();
    });

    it('lets an administrator in', function () {
        Sanctum::actingAs($this->support, ['*'], 'admin');

        $this->getJson('/api/v1/admin/flags')->assertOk();
    });
});

describe('payout approval', function () {
    beforeEach(function () {
        $this->customer = User::factory()->create();
        ($this->credit)($this->customer, '30000');

        $account = BankAccount::factory()->payable()->create(['user_id' => $this->customer->id]);

        Sanctum::actingAs($this->customer, ['profile:customer']);
        Queue::fake();

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => (int) config('nelo.withdrawal.auto_approve_below_kobo') + 1,
            'bank_account_id' => $account->id,
        ])->assertAccepted();

        $this->payout = Payout::sole();
    });

    it('will not let support release money', function () {
        Sanctum::actingAs($this->support, ['*'], 'admin');

        // Reading the queue and paying out are different jobs.
        $this->postJson("/api/v1/admin/payouts/{$this->payout->id}/approve")->assertForbidden();

        expect($this->payout->fresh()->status)->toBe(Payout::PENDING_APPROVAL);
    });

    it('lets finance release it', function () {
        Sanctum::actingAs($this->finance, ['*'], 'admin');

        $this->postJson("/api/v1/admin/payouts/{$this->payout->id}/approve")
            ->assertOk()
            ->assertJsonPath('released', true);

        expect($this->payout->fresh()->status)->toBe(Payout::QUEUED);
        Queue::assertPushed(SendPayoutTransfer::class);
    });

    it('gives the money back when a payout is rejected', function () {
        Sanctum::actingAs($this->finance, ['*'], 'admin');

        $this->postJson("/api/v1/admin/payouts/{$this->payout->id}/reject", [
            'reason' => 'Could not verify the account holder',
        ])->assertOk()->assertJsonPath('refunded', true);

        // They asked for their money and we said no. Leaving them short would
        // be theft by process.
        expect($this->payout->fresh()->status)->toBe(Payout::FAILED)
            ->and($this->wallet->forUser($this->customer)->fresh()->balance())
            ->toEqualMoney(naira(30000));
    });
});

describe('the review queue', function () {
    beforeEach(function () {
        $this->connection = Connection::factory()->create();

        $this->flag = ConnectionFlag::create([
            'connection_id' => $this->connection->id,
            'reported_by' => $this->connection->user_id,
            'reporter_side' => 'customer',
            'reason' => 'spam',
            'status' => ConnectionFlag::OPEN,
        ]);

        Sanctum::actingAs($this->support, ['*'], 'admin');
    });

    it('breaks the connection when a flag is upheld', function () {
        $this->postJson("/api/v1/admin/flags/{$this->flag->id}/uphold", [
            'note' => 'Confirmed from message logs',
        ])->assertOk();

        expect($this->flag->fresh()->status)->toBe(ConnectionFlag::UPHELD)
            ->and($this->connection->fresh()->status)->toBe(Connection::BROKEN);
    });

    it('leaves the connection alone when a flag is dismissed', function () {
        $this->postJson("/api/v1/admin/flags/{$this->flag->id}/dismiss")->assertOk();

        expect($this->flag->fresh()->status)->toBe(ConnectionFlag::DISMISSED)
            ->and($this->connection->fresh()->isActive())->toBeTrue();
    });

    it('records who decided, for the audit trail', function () {
        $this->postJson("/api/v1/admin/flags/{$this->flag->id}/uphold")->assertOk();

        $logged = Activity::where('description', 'flag.upheld')->sole();

        expect($logged->causer_id)->toBe($this->support->id)
            ->and($logged->causer_type)->toBe($this->support->getMorphClass());
    });
});

describe('story moderation', function () {
    it('keeps a rejected story out of the feed without deleting it', function () {
        $story = Story::factory()->live()->create();

        Sanctum::actingAs($this->support, ['*'], 'admin');

        $this->postJson("/api/v1/admin/stories/{$story->id}/reject", [
            'note' => 'Misleading claims',
        ])->assertOk();

        // The record of what was posted has to survive the takedown.
        expect(Story::find($story->id))->not->toBeNull()
            ->and($story->fresh()->moderation_status)->toBe(Story::MODERATION_REJECTED)
            ->and($story->fresh()->isPlayable())->toBeFalse();
    });

    it('lets an approved story into the feed', function () {
        $story = Story::factory()->live()->create();

        Sanctum::actingAs($this->support, ['*'], 'admin');
        $this->postJson("/api/v1/admin/stories/{$story->id}/approve")->assertOk();

        expect($story->fresh()->isPlayable())->toBeTrue();
    });
});

describe('reconciliation', function () {
    it('answers 200 when the books balance', function () {
        Sanctum::actingAs($this->finance, ['*'], 'admin');

        $this->getJson('/api/v1/admin/reconcile')->assertOk()->assertJsonPath('sound', true);
    });

    it('answers 409 on drift, so a monitor can alert on it', function () {
        $user = User::factory()->create();
        ($this->credit)($user, '100');

        $this->wallet->forUser($user)->forceFill(['balance_kobo' => 999_999])->save();

        Sanctum::actingAs($this->finance, ['*'], 'admin');

        // Watchable as a URL: drift becomes an alert rather than something
        // noticed weeks later.
        $this->getJson('/api/v1/admin/reconcile')
            ->assertStatus(409)
            ->assertJsonPath('sound', false);
    });
});

describe('NDPA — export', function () {
    it('includes who was given the number, which nobody can reconstruct alone', function () {
        $connection = Connection::factory()->create();

        ContactDisclosure::create([
            'subject_type' => $connection->user->getMorphClass(),
            'subject_id' => $connection->user_id,
            'recipient_type' => $connection->business->getMorphClass(),
            'recipient_id' => $connection->business_id,
            'connection_id' => $connection->id,
            'basis' => ContactDisclosure::BASIS_MUTUAL_SYNC,
            'disclosed_at' => now(),
            'created_at' => now(),
        ]);

        Sanctum::actingAs($connection->user, ['profile:customer']);

        $this->getJson('/api/v1/me/export')
            ->assertOk()
            ->assertJsonPath('contact_disclosures.0.disclosed_to', $connection->business->name)
            ->assertJsonPath('contact_disclosures.0.basis', 'mutual_sync')
            ->assertJsonStructure(['account', 'consents', 'rewards', 'wallet']);
    });
});

describe('NDPA — erasure', function () {
    it('destroys the personal data and keeps the financial skeleton', function () {
        $connection = Connection::factory()->create();
        $user = $connection->user;

        $reward = Reward::create([
            'connection_id' => $connection->id,
            'user_id' => $user->id,
            'business_id' => $connection->business_id,
            'amount_kobo' => 2_500,
            'sync_price_kobo' => 3_600,
            'status' => RewardStatus::Cleared,
            'synced_at' => now()->subDays(6),
            'clears_at' => now()->subDay(),
        ]);

        BankAccount::factory()->payable()->create(['user_id' => $user->id]);

        Sanctum::actingAs($user, ['profile:customer']);

        $this->deleteJson('/api/v1/me')->assertNoContent();

        $user->refresh();

        // Gone.
        expect($user->name)->toBeNull()
            ->and($user->dob)->toBeNull()
            ->and($user->state)->toBeNull()
            ->and($user->phone)->not->toContain('234')
            ->and($user->anonymised_at)->not->toBeNull()
            ->and($user->bankAccounts()->count())->toBe(0)
            ->and($user->tokens()->count())->toBe(0);

        // Kept: a ledger with holes in it is not a ledger.
        expect(Reward::find($reward->id))->not->toBeNull()
            ->and(Reward::find($reward->id)->amount_kobo)->toBe(2_500);
    });

    it('keeps the consent records, which are the evidence for past processing', function () {
        $user = User::factory()->create();
        $user->consents()->create([
            'document_id' => 'terms.user',
            'version' => '1.1',
            'audience' => 'user',
            'accepted_at' => now(),
        ]);

        Sanctum::actingAs($user, ['profile:customer']);
        $this->deleteJson('/api/v1/me')->assertNoContent();

        // Deleting these to honour an erasure would leave us unable to defend
        // the processing that happened while they were here.
        expect($user->consents()->count())->toBe(1);
    });

    it('refuses while money is still in the account', function () {
        $user = User::factory()->create();
        ($this->credit)($user, '500');

        Sanctum::actingAs($user, ['profile:customer']);

        // Erasing would strand it: a balance nobody can ever claim.
        $this->deleteJson('/api/v1/me')
            ->assertStatus(409)
            ->assertJsonPath('error', 'balance_remaining');

        expect($user->fresh()->anonymised_at)->toBeNull();
    });

    it('refuses while a withdrawal is in flight', function () {
        $user = User::factory()->create();
        ($this->credit)($user, '1000');
        $account = BankAccount::factory()->payable()->create(['user_id' => $user->id]);

        Sanctum::actingAs($user, ['profile:customer']);
        Queue::fake();

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 100_000,
            'bank_account_id' => $account->id,
        ])->assertAccepted();

        // A transfer heading to a bank account we are about to delete, with
        // nobody to tell when it fails.
        $this->deleteJson('/api/v1/me')
            ->assertStatus(409)
            ->assertJsonPath('error', 'payout_in_flight');
    });

    it('takes an anonymised account out of every lead search', function () {
        $business = Business::factory()->create();
        $user = User::factory()->create();

        Sanctum::actingAs($user, ['profile:customer']);
        $this->deleteJson('/api/v1/me')->assertNoContent();

        expect($user->fresh()->isReachable())->toBeFalse();
    });

    it('only lets an owner erase somebody else', function () {
        $user = User::factory()->create();

        Sanctum::actingAs($this->finance, ['*'], 'admin');
        $this->deleteJson("/api/v1/admin/users/{$user->id}")->assertForbidden();

        Sanctum::actingAs($this->owner, ['*'], 'admin');
        $this->deleteJson("/api/v1/admin/users/{$user->id}")->assertOk();

        expect($user->fresh()->anonymised_at)->not->toBeNull();
    });
});

describe('verification tiers', function () {
    it('is admin-only, never self-service', function () {
        $business = Business::factory()->create();

        Sanctum::actingAs($business->user, ['profile:business']);

        // A merchant who could set their own tier would rank themselves to
        // the top of Discover for free.
        $this->postJson("/api/v1/admin/businesses/{$business->id}/verification", [
            'tier' => Business::TIER_GOLD,
        ])->assertUnauthorized();
    });

    it('grants and revokes a badge', function () {
        $business = Business::factory()->create();

        Sanctum::actingAs($this->support, ['*'], 'admin');

        $this->postJson("/api/v1/admin/businesses/{$business->id}/verification", [
            'tier' => Business::TIER_GOLD,
        ])->assertOk();

        expect($business->fresh()->isVerified())->toBeTrue();

        $this->postJson("/api/v1/admin/businesses/{$business->id}/verification", [
            'tier' => Business::TIER_NONE,
        ])->assertOk();

        expect($business->fresh()->isVerified())->toBeFalse();
    });
});
