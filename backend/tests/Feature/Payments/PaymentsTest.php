<?php

declare(strict_types=1);

use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Ledger\Wallet;
use App\Domain\Payments\SettleTopUp;
use App\Jobs\SendPayoutTransfer;
use App\Models\BankAccount;
use App\Models\Business;
use App\Models\Payout;
use App\Models\TopUp;
use App\Models\User;
use App\Models\WebhookEvent;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;

beforeEach(function () {
    config([
        'services.paystack.secret' => 'sk_test_secret',
        'services.paystack.base_url' => 'https://api.paystack.co',
    ]);

    $this->wallet = app(Wallet::class);

    $this->merchantUser = User::factory()->create();
    $this->business = Business::factory()->create([
        'user_id' => $this->merchantUser->id,
        'email' => 'shop@example.com',
    ]);

    $this->customer = User::factory()->create();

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

    $this->signed = fn (array $payload) => [
        'x-paystack-signature' => hash_hmac('sha512', json_encode($payload), 'sk_test_secret'),
    ];
});

describe('withdrawal bounds are ours, not the gateway\'s', function () {
    beforeEach(function () {
        ($this->credit)($this->customer, '40000');

        $this->account = BankAccount::factory()->payable()->create([
            'user_id' => $this->customer->id,
        ]);

        Sanctum::actingAs($this->customer, ['profile:customer']);
        Queue::fake();
    });

    it('refuses below the minimum', function () {
        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => (int) config('nelo.withdrawal.min_kobo') - 1,
            'bank_account_id' => $this->account->id,
        ])->assertStatus(422)->assertJsonPath('error', 'below_minimum');

        expect(Payout::count())->toBe(0);
    });

    it('refuses above the maximum', function () {
        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => (int) config('nelo.withdrawal.max_kobo') + 1,
            'bank_account_id' => $this->account->id,
        ])->assertStatus(422)->assertJsonPath('error', 'above_maximum');
    });

    it('refuses more than the balance', function () {
        $poor = User::factory()->create();
        $account = BankAccount::factory()->payable()->create(['user_id' => $poor->id]);

        Sanctum::actingAs($poor, ['profile:customer']);

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 100_000,
            'bank_account_id' => $account->id,
        ])->assertStatus(422)->assertJsonPath('error', 'insufficient_funds');
    });

    it('refuses an account that was never confirmed with the bank', function () {
        $unresolved = BankAccount::factory()->create(['user_id' => $this->customer->id]);

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 100_000,
            'bank_account_id' => $unresolved->id,
        ])->assertStatus(422)->assertJsonPath('error', 'account_not_payable');
    });

    it('refuses somebody else\'s account', function () {
        $theirs = BankAccount::factory()->payable()->create();

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 100_000,
            'bank_account_id' => $theirs->id,
        ])->assertForbidden()->assertJsonPath('error', 'account_not_yours');
    });

    it('allows only one withdrawal in flight', function () {
        $payload = ['amount_kobo' => 100_000, 'bank_account_id' => $this->account->id];

        $this->postJson('/api/v1/customer/wallet/withdraw', $payload)->assertAccepted();

        // Two in flight is how a balance check passes twice against money
        // already spoken for.
        $this->postJson('/api/v1/customer/wallet/withdraw', $payload)
            ->assertStatus(409)
            ->assertJsonPath('error', 'withdrawal_in_flight');

        expect(Payout::count())->toBe(1);
    });

    it('holds the daily ceiling across separate withdrawals', function () {
        $daily = (int) config('nelo.withdrawal.daily_max_kobo');
        $max = (int) config('nelo.withdrawal.max_kobo');

        // Funded well past the daily ceiling, so it is the ceiling that stops
        // this and not the balance — otherwise the test would pass without
        // the limit existing at all.
        ($this->credit)($this->customer, (string) (intdiv($daily, 100) * 2));

        // Walk up to the ceiling, settling each so the next is allowed.
        for ($spent = 0; $spent + $max <= $daily; $spent += $max) {
            $this->postJson('/api/v1/customer/wallet/withdraw', [
                'amount_kobo' => $max,
                'bank_account_id' => $this->account->id,
            ])->assertAccepted();

            Payout::latest('id')->first()->forceFill(['status' => Payout::SUCCESS])->save();
        }

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => (int) config('nelo.withdrawal.min_kobo'),
            'bank_account_id' => $this->account->id,
        ])->assertStatus(429)->assertJsonPath('error', 'daily_limit_reached');
    });
});

describe('a withdrawal debits immediately', function () {
    beforeEach(function () {
        ($this->credit)($this->customer, '1000');
        $this->account = BankAccount::factory()->payable()->create(['user_id' => $this->customer->id]);
        Sanctum::actingAs($this->customer, ['profile:customer']);
        Queue::fake();
    });

    it('takes the money out of the balance at request, not at settlement', function () {
        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 50_000,
            'bank_account_id' => $this->account->id,
        ])->assertAccepted();

        // Otherwise the same ₦500 is withdrawable again while the first
        // transfer is still in flight.
        expect($this->wallet->forUser($this->customer)->fresh()->balance())
            ->toEqualMoney(naira(500));
    });

    it('queues the transfer when it needs no human', function () {
        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 50_000,
            'bank_account_id' => $this->account->id,
        ])->assertJsonPath('under_review', false);

        Queue::assertPushed(SendPayoutTransfer::class);
    });

    it('holds a large withdrawal for review instead of sending it', function () {
        ($this->credit)($this->customer, '30000');

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => (int) config('nelo.withdrawal.auto_approve_below_kobo') + 1,
            'bank_account_id' => $this->account->id,
        ])->assertAccepted()->assertJsonPath('under_review', true);

        // Under review, but the money is still debited — an approval queue
        // that leaves it spendable is not a control.
        Queue::assertNotPushed(SendPayoutTransfer::class);
        expect(Payout::sole()->status)->toBe(Payout::PENDING_APPROVAL);
    });
});

describe('the paystack webhook', function () {
    it('refuses an unsigned call', function () {
        $this->postJson('/webhooks/paystack', ['event' => 'charge.success'])
            ->assertStatus(401)
            ->assertJsonPath('error', 'invalid_signature');

        expect(WebhookEvent::count())->toBe(0);
    });

    it('refuses a forged signature', function () {
        $payload = ['event' => 'charge.success', 'data' => []];

        $this->call('POST', '/webhooks/paystack', [], [], [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => 'not-the-signature', 'CONTENT_TYPE' => 'application/json'],
            json_encode($payload))
            ->assertStatus(401);
    });

    it('credits the wallet on a signed charge.success', function () {
        $topUp = TopUp::create([
            'business_id' => $this->business->id,
            'amount_kobo' => 500_000,
            'status' => TopUp::PENDING,
            'reference' => 'NELO_TU_TEST',
        ]);

        $payload = [
            'event' => 'charge.success',
            'data' => ['reference' => 'NELO_TU_TEST', 'amount' => 500_000, 'status' => 'success'],
        ];

        $this->call('POST', '/webhooks/paystack', [], [], [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
                'CONTENT_TYPE' => 'application/json'],
            json_encode($payload))->assertOk();

        expect($topUp->fresh()->status)->toBe(TopUp::SUCCESS)
            ->and($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(5000));
    });

    it('credits exactly once when the same delivery arrives twice', function () {
        TopUp::create([
            'business_id' => $this->business->id,
            'amount_kobo' => 500_000,
            'status' => TopUp::PENDING,
            'reference' => 'NELO_TU_TEST',
        ]);

        $payload = [
            'event' => 'charge.success',
            'data' => ['reference' => 'NELO_TU_TEST', 'amount' => 500_000],
        ];
        $headers = ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
            'CONTENT_TYPE' => 'application/json'];

        $this->call('POST', '/webhooks/paystack', [], [], [], $headers, json_encode($payload))->assertOk();

        // The replay Paystack will send if our first 200 goes missing. This is
        // the most expensive bug in a payments integration.
        $this->call('POST', '/webhooks/paystack', [], [], [], $headers, json_encode($payload))
            ->assertOk()
            ->assertJsonPath('status', 'duplicate');

        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(5000))
            ->and(WebhookEvent::count())->toBe(1);
    });

    it('credits what Paystack says was paid, not what we asked for', function () {
        $topUp = TopUp::create([
            'business_id' => $this->business->id,
            'amount_kobo' => 500_000,
            'status' => TopUp::PENDING,
            'reference' => 'NELO_TU_TEST',
        ]);

        // The customer edited the amount at checkout.
        $payload = [
            'event' => 'charge.success',
            'data' => ['reference' => 'NELO_TU_TEST', 'amount' => 200_000],
        ];

        $this->call('POST', '/webhooks/paystack', [], [], [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
                'CONTENT_TYPE' => 'application/json'],
            json_encode($payload))->assertOk();

        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(2000))
            ->and($topUp->fresh()->amount_kobo)->toBe(200_000);
    });

    it('gives the money back when a transfer fails', function () {
        ($this->credit)($this->customer, '1000');
        $account = BankAccount::factory()->payable()->create(['user_id' => $this->customer->id]);

        Sanctum::actingAs($this->customer, ['profile:customer']);
        Queue::fake();

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 50_000,
            'bank_account_id' => $account->id,
        ]);

        $payout = Payout::sole();

        $payload = [
            'event' => 'transfer.failed',
            'data' => ['reference' => $payout->reference, 'reason' => 'Account closed'],
        ];

        $this->call('POST', '/webhooks/paystack', [], [], [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
                'CONTENT_TYPE' => 'application/json'],
            json_encode($payload))->assertOk();

        // A compensating credit, not an erased debit: the statement shows the
        // withdrawal and then the refund, which is what the bank shows too.
        expect($payout->fresh()->status)->toBe(Payout::FAILED)
            ->and($payout->fresh()->failure_reason)->toBe('Account closed')
            ->and($this->wallet->forUser($this->customer)->fresh()->balance())
            ->toEqualMoney(naira(1000))
            ->and(app(ReconcileLedger::class)()->isSound())->toBeTrue();
    });

    it('does not refund twice when the failure is redelivered', function () {
        ($this->credit)($this->customer, '1000');
        $account = BankAccount::factory()->payable()->create(['user_id' => $this->customer->id]);
        Sanctum::actingAs($this->customer, ['profile:customer']);
        Queue::fake();

        $this->postJson('/api/v1/customer/wallet/withdraw', [
            'amount_kobo' => 50_000,
            'bank_account_id' => $account->id,
        ]);

        $payout = Payout::sole();

        foreach (['transfer.failed', 'transfer.reversed'] as $event) {
            $payload = ['event' => $event, 'data' => ['reference' => $payout->reference]];

            $this->call('POST', '/webhooks/paystack', [], [], [],
                ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
                    'CONTENT_TYPE' => 'application/json'],
                json_encode($payload))->assertOk();
        }

        expect($this->wallet->forUser($this->customer)->fresh()->balance())
            ->toEqualMoney(naira(1000));
    });

    it('asks Paystack to come back when processing throws', function () {
        TopUp::create([
            'business_id' => $this->business->id,
            'amount_kobo' => 500_000,
            'status' => TopUp::PENDING,
            'reference' => 'NELO_TU_TEST',
        ]);

        // Stands in for the database blinking mid-settlement.
        $this->app->instance(SettleTopUp::class, new class extends SettleTopUp
        {
            public function __construct() {}

            public function __invoke($topUp, $paid, array $gatewayResponse = []): bool
            {
                throw new RuntimeException('lock wait timeout');
            }
        });

        $payload = [
            'event' => 'charge.success',
            'data' => ['reference' => 'NELO_TU_TEST', 'amount' => 500_000],
        ];

        // A 200 here would mean the merchant paid and was never credited,
        // with a log line as the only trace.
        $this->call('POST', '/webhooks/paystack', [], [], [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
                'CONTENT_TYPE' => 'application/json'],
            json_encode($payload))->assertStatus(500);

        $event = WebhookEvent::sole();

        expect($event->processed_at)->toBeNull()
            ->and($event->error)->toContain('lock wait timeout');
    });

    it('lets the retry of a failed delivery through, and settles it', function () {
        $topUp = TopUp::create([
            'business_id' => $this->business->id,
            'amount_kobo' => 500_000,
            'status' => TopUp::PENDING,
            'reference' => 'NELO_TU_TEST',
        ]);

        $payload = [
            'event' => 'charge.success',
            'data' => ['reference' => 'NELO_TU_TEST', 'amount' => 500_000],
        ];
        $headers = ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
            'CONTENT_TYPE' => 'application/json'];

        // First delivery fails.
        $this->app->instance(SettleTopUp::class, new class extends SettleTopUp
        {
            public function __construct() {}

            public function __invoke($topUp, $paid, array $gatewayResponse = []): bool
            {
                throw new RuntimeException('transient');
            }
        });

        $this->call('POST', '/webhooks/paystack', [], [], [], $headers, json_encode($payload))
            ->assertStatus(500);

        expect($topUp->fresh()->status)->toBe(TopUp::PENDING);

        // The retry carries the same body, so the fingerprint collides. It
        // must NOT be dismissed as a duplicate — the work never happened.
        $this->app->forgetInstance(SettleTopUp::class);

        $this->call('POST', '/webhooks/paystack', [], [], [], $headers, json_encode($payload))
            ->assertOk()
            ->assertJsonPath('status', 'ok');

        expect($topUp->fresh()->status)->toBe(TopUp::SUCCESS)
            ->and($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(5000))
            ->and(WebhookEvent::sole()->processed_at)->not->toBeNull();
    });

    it('acknowledges an event it cannot place, rather than looping forever', function () {
        $payload = ['event' => 'charge.success', 'data' => ['reference' => 'NOT_OURS', 'amount' => 1000]];

        // A non-200 makes Paystack retry, and retrying will not make an
        // unknown reference exist.
        $this->call('POST', '/webhooks/paystack', [], [], [],
            ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
                'CONTENT_TYPE' => 'application/json'],
            json_encode($payload))->assertOk();
    });
});

describe('merchant top-up', function () {
    it('returns a checkout link and credits nothing yet', function () {
        Http::fake(['*/transaction/initialize' => Http::response([
            'status' => true,
            'data' => ['authorization_url' => 'https://checkout.paystack.com/abc', 'reference' => 'NELO_TU_X'],
        ])]);

        Sanctum::actingAs($this->merchantUser, ['profile:business']);

        $this->postJson('/api/v1/business/wallet/top-up', ['amount_kobo' => 500_000])
            ->assertCreated()
            ->assertJsonPath('authorization_url', 'https://checkout.paystack.com/abc');

        // A browser reaching a success URL proves only that a browser reached
        // a URL. The wallet moves on the webhook.
        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(0))
            ->and(TopUp::sole()->status)->toBe(TopUp::PENDING);
    });
});

describe('bank accounts', function () {
    it('stores the name the bank returns, never the one typed', function () {
        Http::fake([
            '*/bank/resolve*' => Http::response([
                'status' => true,
                'data' => ['account_name' => 'MIRACLE OJEVWE', 'account_number' => '0123456789'],
            ]),
            '*/transferrecipient' => Http::response([
                'status' => true,
                'data' => ['recipient_code' => 'RCP_test123'],
            ]),
        ]);

        Sanctum::actingAs($this->customer, ['profile:customer']);

        $this->postJson('/api/v1/customer/wallet/bank-accounts', [
            'account_number' => '0123456789',
            'bank_code' => '058',
            'bank_name' => 'GTBank',
        ])->assertCreated()
            ->assertJsonPath('account_name', 'MIRACLE OJEVWE')
            ->assertJsonPath('masked_number', '••••6789')
            ->assertJsonPath('is_payable', true);
    });
});

it('keeps the ledger sound across a full money lifecycle', function () {
    ($this->credit)($this->customer, '1000');
    $account = BankAccount::factory()->payable()->create(['user_id' => $this->customer->id]);

    Sanctum::actingAs($this->customer, ['profile:customer']);
    Queue::fake();

    $this->postJson('/api/v1/customer/wallet/withdraw', [
        'amount_kobo' => 50_000,
        'bank_account_id' => $account->id,
    ]);

    $payload = ['event' => 'transfer.success', 'data' => ['reference' => Payout::sole()->reference]];

    $this->call('POST', '/webhooks/paystack', [], [], [],
        ['HTTP_X_PAYSTACK_SIGNATURE' => ($this->signed)($payload)['x-paystack-signature'],
            'CONTENT_TYPE' => 'application/json'],
        json_encode($payload))->assertOk();

    expect(Payout::sole()->status)->toBe(Payout::SUCCESS)
        ->and($this->wallet->forUser($this->customer)->fresh()->balance())->toEqualMoney(naira(500))
        ->and(app(ReconcileLedger::class)()->isSound())->toBeTrue();
});
