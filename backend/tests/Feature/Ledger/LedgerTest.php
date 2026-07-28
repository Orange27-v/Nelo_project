<?php

declare(strict_types=1);

use App\Domain\Ledger\AccountKind;
use App\Domain\Ledger\CaptureHold;
use App\Domain\Ledger\InsufficientFunds;
use App\Domain\Ledger\Leg;
use App\Domain\Ledger\PlaceHold;
use App\Domain\Ledger\PostTransaction;
use App\Domain\Ledger\ReconcileLedger;
use App\Domain\Ledger\ReleaseHold;
use App\Domain\Ledger\UnbalancedTransaction;
use App\Domain\Ledger\Wallet;
use App\Models\Business;
use App\Models\LedgerEntry;
use App\Models\LedgerTransaction;
use App\Models\User;

beforeEach(function () {
    $this->wallet = app(Wallet::class);
    $this->post = app(PostTransaction::class);

    $this->business = Business::factory()->create();
    $this->user = User::factory()->create();
});

/** Money in from Paystack, so a merchant has something to spend. */
function topUp(Business $business, string $naira, string $key = 'top-up'): void
{
    $wallet = app(Wallet::class);

    app(PostTransaction::class)(
        type: 'topup',
        legs: [
            Leg::debit($wallet->settlement(), naira($naira)),
            Leg::credit($wallet->forBusiness($business), naira($naira)),
        ],
        idempotencyKey: $key,
    );
}

describe('the balance invariant', function () {
    it('refuses a transaction whose debits do not equal its credits', function () {
        expect(fn () => ($this->post)(
            type: 'broken',
            legs: [
                Leg::debit($this->wallet->settlement(), naira(100)),
                Leg::credit($this->wallet->forBusiness($this->business), naira(90)),
            ],
            idempotencyKey: 'broken-1',
        ))->toThrow(UnbalancedTransaction::class);

        // Nothing written at all — not even the balanced half.
        expect(LedgerTransaction::count())->toBe(0)
            ->and(LedgerEntry::count())->toBe(0);
    });

    it('refuses a transaction with no legs', function () {
        expect(fn () => ($this->post)('empty', [], 'empty-1'))
            ->toThrow(UnbalancedTransaction::class);
    });

    it('refuses a negative leg, because the direction carries the sign', function () {
        expect(fn () => Leg::credit($this->wallet->settlement(), kobo(-100)))
            ->toThrow(InvalidArgumentException::class);
    });

    it('keeps the whole system summing to zero through a full lifecycle', function () {
        topUp($this->business, '1000');

        app(PlaceHold::class)($this->business, naira(36), 'hold-1');
        app(CaptureHold::class)($this->business, $this->user, naira(25), naira(11), 'capture-1');

        $report = app(ReconcileLedger::class)();

        expect($report->isSound())->toBeTrue($report->summary())
            ->and($report->total)->toEqualMoney(naira(0));
    });
});

describe('idempotency', function () {
    it('returns the original instead of moving money twice', function () {
        topUp($this->business, '1000', 'the-same-key');
        topUp($this->business, '1000', 'the-same-key');

        // A replayed Paystack webhook must not credit a second ₦1,000.
        expect(LedgerTransaction::count())->toBe(1)
            ->and($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(1000));
    });

    it('treats a different key as a different movement', function () {
        topUp($this->business, '1000', 'first');
        topUp($this->business, '1000', 'second');

        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(2000));
    });
});

describe('solvency', function () {
    it('will not let a merchant spend money it does not have', function () {
        topUp($this->business, '20');

        expect(fn () => app(PlaceHold::class)($this->business, naira(36), 'hold-1'))
            ->toThrow(InsufficientFunds::class);

        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(20));
    });

    it('says how far short the merchant is, so the app can price the top-up', function () {
        topUp($this->business, '20');

        try {
            app(PlaceHold::class)($this->business, naira(36), 'hold-1');
            $this->fail('expected InsufficientFunds');
        } catch (InsufficientFunds $e) {
            expect($e->available)->toEqualMoney(naira(20))
                ->and($e->required)->toEqualMoney(naira(36))
                ->and($e->shortfall())->toEqualMoney(naira(16))
                ->and($e->render(request())->getStatusCode())->toBe(422);
        }
    });

    it('lets the settlement account go negative, since money entered from outside', function () {
        topUp($this->business, '1000');

        expect($this->wallet->settlement()->fresh()->balance())
            ->toEqualMoney(naira(-1000));
    });

    it('will not let a customer withdraw more than they earned', function () {
        expect(fn () => ($this->post)(
            type: 'payout',
            legs: [
                Leg::debit($this->wallet->forUser($this->user), naira(500)),
                Leg::credit($this->wallet->settlement(), naira(500)),
            ],
            idempotencyKey: 'payout-1',
        ))->toThrow(InsufficientFunds::class);
    });
});

describe('holding, capturing and releasing', function () {
    beforeEach(fn () => topUp($this->business, '1000'));

    it('moves money out of reach without paying anyone', function () {
        app(PlaceHold::class)($this->business, naira(36), 'hold-1');

        // The merchant cannot spend it and the customer has not earned it.
        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(964))
            ->and($this->wallet->heldFor($this->business)->fresh()->balance())
            ->toEqualMoney(naira(36))
            ->and($this->wallet->forUser($this->user)->fresh()->balance())
            ->toEqualMoney(naira(0));
    });

    it('splits the hold between the customer and the platform on capture', function () {
        app(PlaceHold::class)($this->business, naira(36), 'hold-1');
        app(CaptureHold::class)($this->business, $this->user, naira(25), naira(11), 'capture-1');

        expect($this->wallet->heldFor($this->business)->fresh()->balance())
            ->toEqualMoney(naira(0))
            ->and($this->wallet->forUser($this->user)->fresh()->balance())
            ->toEqualMoney(naira(25))
            ->and($this->wallet->platformRevenue()->fresh()->balance())
            ->toEqualMoney(naira(11));
    });

    it('gives the whole amount back on release, platform share included', function () {
        app(PlaceHold::class)($this->business, naira(36), 'hold-1');
        app(ReleaseHold::class)($this->business, naira(36), 'release-1');

        // Nelo takes nothing from a connection that did not hold.
        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(1000))
            ->and($this->wallet->heldFor($this->business)->fresh()->balance())
            ->toEqualMoney(naira(0))
            ->and($this->wallet->platformRevenue()->fresh()->balance())
            ->toEqualMoney(naira(0));
    });

    it('cannot release more than is held', function () {
        app(PlaceHold::class)($this->business, naira(36), 'hold-1');

        expect(fn () => app(ReleaseHold::class)($this->business, naira(72), 'release-1'))
            ->toThrow(InsufficientFunds::class);
    });

    it('holds many syncs at once without letting the wallet go under', function () {
        // ₦1,000 covers 27 holds of ₦36 with ₦28 left over.
        for ($i = 0; $i < 27; $i++) {
            app(PlaceHold::class)($this->business, naira(36), "hold-{$i}");
        }

        expect($this->wallet->forBusiness($this->business)->fresh()->balance())
            ->toEqualMoney(naira(28));

        expect(fn () => app(PlaceHold::class)($this->business, naira(36), 'hold-28'))
            ->toThrow(InsufficientFunds::class);
    });
});

describe('the audit trail', function () {
    it('records a running balance on every entry', function () {
        topUp($this->business, '1000');
        app(PlaceHold::class)($this->business, naira(36), 'hold-1');

        $account = $this->wallet->forBusiness($this->business);

        $running = LedgerEntry::where('account_id', $account->id)
            ->orderBy('id')
            ->pluck('balance_after_kobo')
            ->all();

        // A statement can be rendered without replaying the whole history.
        expect($running)->toBe([100_000, 96_400]);
    });

    it('never updates an entry once written', function () {
        topUp($this->business, '1000');

        $entry = LedgerEntry::first();

        // Append-only in shape as well as in policy: there is no updated_at
        // to set, because nothing ever updates one.
        expect($entry->getAttributes())->not->toHaveKey('updated_at');
    });

    it('ties a movement to what it was about', function () {
        app(PostTransaction::class)(
            type: 'topup',
            legs: [
                Leg::debit($this->wallet->settlement(), naira(1000)),
                Leg::credit($this->wallet->forBusiness($this->business), naira(1000)),
            ],
            idempotencyKey: 'ref-1',
            reference: $this->business,
            metadata: ['paystack_reference' => 'abc123'],
        );

        $transaction = LedgerTransaction::sole();

        expect($transaction->reference_id)->toBe($this->business->id)
            ->and($transaction->metadata['paystack_reference'])->toBe('abc123')
            ->and($transaction->balances())->toBeTrue();
    });
});

describe('reconciliation', function () {
    it('reports a sound ledger', function () {
        topUp($this->business, '1000');

        expect(app(ReconcileLedger::class)()->isSound())->toBeTrue();
    });

    it('catches a balance that was written behind the ledger', function () {
        topUp($this->business, '1000');

        // Exactly what a stray `->update(['balance_kobo' => …])` somewhere in
        // the codebase would look like.
        $account = $this->wallet->forBusiness($this->business);
        $account->forceFill(['balance_kobo' => 999_999])->save();

        $report = app(ReconcileLedger::class)();

        expect($report->isSound())->toBeFalse()
            ->and($report->drifted)->toHaveCount(1)
            ->and($report->drifted[0]['kind'])->toBe(AccountKind::BusinessAvailable->value);
    });

    it('reports drift rather than quietly repairing it', function () {
        topUp($this->business, '1000');

        $account = $this->wallet->forBusiness($this->business);
        $account->forceFill(['balance_kobo' => 999_999])->save();

        app(ReconcileLedger::class)();

        // Correcting the number would hide the bug that produced it.
        expect($account->fresh()->balance_kobo)->toBe(999_999);
    });
});
