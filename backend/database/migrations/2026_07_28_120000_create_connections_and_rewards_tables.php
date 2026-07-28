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
         * A mutual sync: both sides have saved each other.
         *
         * This is the thing a business is buying. It is not a contact that
         * changed hands — it is a relationship that either lasts or does not,
         * which is why `broken_at` and `break_reason` matter as much as
         * `synced_at`.
         */
        Schema::create('connections', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            $table->string('status')->default('active');   // active | broken
            $table->datetime('synced_at');
            $table->datetime('broken_at')->nullable();
            $table->string('break_reason')->nullable();

            $table->timestamps();

            /*
             * One live connection per pair. A second `ConfirmSync` for the
             * same two parties has to find this one rather than open another,
             * and the database is the only place that guarantee survives two
             * concurrent requests.
             */
            $table->unique(['business_id', 'user_id']);
            $table->index(['user_id', 'status']);
            $table->index(['business_id', 'status']);
        });

        /*
         * A reward owed for one connection that holds.
         *
         * Its status is deliberately INDEPENDENT of the connection's. R3 says
         * a business dropping the customer must not cost the customer their
         * reward — otherwise a business could take the connection, drop it on
         * day four and keep its money. So a broken connection can still have a
         * reward that clears.
         */
        Schema::create('rewards', function (Blueprint $table) {
            $table->id();
            /*
             * Restricted, not cascaded. A reward is a financial record: it is
             * the evidence behind a payment, and it is what enforces "one
             * reward per business, ever". Deleting the connection it came
             * from must not be able to erase it — an erasure request
             * anonymises the account instead (see the NDPA notes).
             */
            $table->foreignId('connection_id')->constrained()->restrictOnDelete();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->foreignId('business_id')->constrained()->restrictOnDelete();

            // What the customer gets, and what the business is charged. Held
            // per row rather than read from config at clearance time, so
            // changing the price never rewrites the value of a reward someone
            // has already earned.
            $table->unsignedBigInteger('amount_kobo');
            $table->unsignedBigInteger('sync_price_kobo');

            $table->string('status')->default('pending'); // pending|cleared|forfeited
            $table->datetime('synced_at');
            $table->datetime('clears_at');
            $table->datetime('cleared_at')->nullable();
            $table->datetime('forfeited_at')->nullable();
            $table->string('forfeit_reason')->nullable();

            // The three movements this reward can produce, for the audit line
            // on a transaction detail screen.
            $table->uuid('hold_transaction_id')->nullable();
            $table->uuid('settlement_transaction_id')->nullable();

            $table->timestamps();

            /*
             * R5 — one reward per business, ever.
             *
             * Enforced here rather than in application code because that is
             * the only place it cannot be raced. It also closes the weak spot
             * `pending_reward.dart` documents: the client falls back to a
             * display name for business identity because it has no stable id,
             * and two businesses can share a name. These are real ids.
             */
            $table->unique(['user_id', 'business_id']);

            // The sweeper's query: everything pending that has come due.
            $table->index(['status', 'clears_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('rewards');
        Schema::dropIfExists('connections');
    }
};
