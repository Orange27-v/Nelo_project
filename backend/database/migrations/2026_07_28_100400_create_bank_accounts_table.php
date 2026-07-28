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
         * Where a payout lands. Mirrors `BankAccount` on the client.
         *
         * A withdrawal moves a customer's own earnings to their own account,
         * so there is no recipient concept — but the account name still has
         * to be the one the bank returns from resolution, not one the user
         * typed, or a payout can be routed to a stranger's account by typo.
         */
        Schema::create('bank_accounts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            $table->string('account_name');
            $table->string('account_number', 20);
            $table->string('bank_name');
            $table->string('bank_code', 10);

            // Created once at Paystack and reused for every transfer.
            $table->string('paystack_recipient_code')->nullable()->unique();

            $table->datetime('resolved_at')->nullable();
            $table->boolean('is_default')->default(true);
            $table->timestamps();

            $table->unique(['user_id', 'account_number', 'bank_code']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('bank_accounts');
    }
};
