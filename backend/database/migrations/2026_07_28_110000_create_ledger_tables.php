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
         * A double-entry ledger, in integer kobo.
         *
         * Every movement of money is a balanced set of entries: the debits
         * equal the credits, so the sum of every balance in the system is
         * always zero. That is not bookkeeping ceremony — it is the property
         * that makes "did we lose money somewhere" a query rather than an
         * investigation.
         */
        Schema::create('ledger_accounts', function (Blueprint $table) {
            $table->id();

            // Null owner for the platform's own accounts.
            $table->nullableMorphs('owner');
            $table->string('kind');

            /*
             * Derived, not authoritative: the entries are the truth and this
             * is a cache of them, kept in the same transaction that writes
             * them. ReconcileLedger recomputes it nightly and alerts on drift
             * rather than quietly repairing it — a balance that disagrees with
             * its own entries is a bug you want to hear about.
             */
            $table->bigInteger('balance_kobo')->default(0);

            $table->timestamps();

            // One account per owner per kind. This is what makes
            // firstOrCreate safe under concurrency.
            $table->unique(['owner_type', 'owner_id', 'kind']);
        });

        /*
         * One movement of money, grouping the entries that balance it.
         */
        Schema::create('ledger_transactions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('type');

            /*
             * The whole idempotency story.
             *
             * A replayed Paystack webhook, a double-tapped withdraw button and
             * a retried queue job all arrive as the same key, and the unique
             * index turns the second one into a no-op instead of a second
             * payment. Nothing writes to this ledger without one.
             */
            $table->string('idempotency_key')->unique();

            // What this movement was about: a reward, a payout, a top-up.
            $table->nullableMorphs('reference');

            $table->json('metadata')->nullable();
            $table->datetime('created_at');

            $table->index(['type', 'created_at']);
        });

        /*
         * Append-only. Nothing here is ever updated or deleted, including by
         * an administrator: a correction is a new, opposite transaction, which
         * is why the admin panel exposes this table read-only.
         */
        Schema::create('ledger_entries', function (Blueprint $table) {
            $table->id();
            $table->foreignUuid('transaction_id')->constrained('ledger_transactions');
            $table->foreignId('account_id')->constrained('ledger_accounts');

            $table->string('direction', 6);          // debit | credit
            $table->unsignedBigInteger('amount_kobo'); // always positive

            // Denormalised so a statement can be rendered without recomputing
            // a running total over the account's whole history.
            $table->bigInteger('balance_after_kobo');

            $table->datetime('created_at');

            $table->index(['account_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ledger_entries');
        Schema::dropIfExists('ledger_transactions');
        Schema::dropIfExists('ledger_accounts');
    }
};
