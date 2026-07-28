<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        /*
         * Money coming in: a merchant funding their wallet.
         *
         * The wallet is credited on the webhook, never on the redirect back
         * from checkout — a browser returning to a success URL proves only
         * that a browser visited a URL.
         */
        Schema::create('top_ups', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->restrictOnDelete();

            $table->unsignedBigInteger('amount_kobo');
            $table->string('status')->default('pending'); // pending|success|failed|abandoned

            // Ours, generated before Paystack sees it, so a response that
            // never arrives can still be reconciled against their dashboard.
            $table->string('reference')->unique();
            $table->string('authorization_url')->nullable();
            $table->string('paystack_reference')->nullable()->index();

            $table->datetime('paid_at')->nullable();
            $table->uuid('ledger_transaction_id')->nullable();
            $table->json('gateway_response')->nullable();
            $table->timestamps();

            $table->index(['business_id', 'status']);
        });

        /*
         * Money going out: a customer withdrawing earnings.
         *
         * The balance is debited when the payout is requested, not when it
         * settles. Otherwise the same ₦500 can be withdrawn twice while the
         * first transfer is still in flight.
         */
        Schema::create('payouts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->foreignId('bank_account_id')->constrained()->restrictOnDelete();

            $table->unsignedBigInteger('amount_kobo');

            // pending_approval|queued|processing|success|failed|reversed
            $table->string('status')->default('queued');

            $table->string('reference')->unique();
            $table->string('paystack_transfer_code')->nullable()->index();

            $table->datetime('requested_at');
            $table->datetime('approved_at')->nullable();
            $table->foreignId('approved_by')->nullable();
            $table->datetime('completed_at')->nullable();
            $table->string('failure_reason')->nullable();

            // The debit at request, and the compensating credit if it fails.
            $table->uuid('ledger_transaction_id')->nullable();
            $table->uuid('reversal_transaction_id')->nullable();

            $table->json('gateway_response')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'status']);
            $table->index(['status', 'requested_at']);
        });

        /*
         * Every webhook we have already seen.
         *
         * Providers retry, and a retry that credits a wallet twice is the most
         * expensive bug in a payments integration. The unique index is the
         * whole defence: a replay collides here and is dropped before it can
         * reach anything that moves money.
         */
        Schema::create('webhook_events', function (Blueprint $table) {
            $table->id();
            $table->string('provider');
            $table->string('event');

            // Provider's own id where they send one, otherwise a hash of the
            // raw body — either way, the same delivery twice is one row.
            $table->string('fingerprint');

            $table->json('payload');
            $table->datetime('received_at');
            $table->datetime('processed_at')->nullable();
            $table->text('error')->nullable();
            $table->timestamps();

            $table->unique(['provider', 'fingerprint']);
            $table->index(['provider', 'event']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('webhook_events');
        Schema::dropIfExists('payouts');
        Schema::dropIfExists('top_ups');
    }
};
