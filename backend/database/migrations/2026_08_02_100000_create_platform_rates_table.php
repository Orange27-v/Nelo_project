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
         * The sync price, and the withdrawal bounds, made settable.
         *
         * These lived in config/nelo.php, which meant changing what a
         * connection pays needed a deploy. That was defensible while there was
         * no back office; now there is one, and "the price is whatever the last
         * deploy said" is not a commercial position anybody can run on.
         *
         * One row, for the same reason view_rates has one: there is exactly one
         * answer to "what does a connection pay today", and a table that
         * allowed two would need a rule for which wins.
         *
         * The defaults deliberately restate config/nelo.php rather than reading
         * it. A migration that computed its defaults from config would bake in
         * whatever the config happened to say on the day it ran, and would then
         * silently disagree with it forever after. PlatformRate::DEFAULTS is
         * the reconciliation point, and RulesConfigTest asserts the two agree.
         */
        Schema::create('platform_rates', function (Blueprint $table) {
            $table->id();

            /*
             * What a business pays for one connection that holds, and how it
             * splits. The split must be exhaustive — price == reward + fee —
             * which is enforced on save rather than here, because a CHECK
             * constraint is not portable across the MySQL the app runs on and
             * the SQLite the tests run on.
             *
             * Kobo. There are no floats anywhere near money.
             */
            $table->unsignedInteger('sync_price_kobo')->default(3_600);   // ₦36
            $table->unsignedInteger('reward_kobo')->default(2_500);       // ₦25
            $table->unsignedInteger('platform_fee_kobo')->default(1_100); // ₦11

            /*
             * Days a connection must survive before its reward clears.
             *
             * This one is different from the money above it, and the difference
             * matters: the legal handbook defines the Verification Period
             * without ever stating a number, so moving the price is a
             * commercial decision but moving THIS changes when a reward
             * forfeits — which is the rule people accepted. See
             * relationship_rules.md R2.
             */
            $table->unsignedSmallInteger('clearance_days')->default(5);

            /*
             * Withdrawal bounds. Paystack will process whatever it is handed,
             * so these exist only because RequestPayout checks them.
             */
            $table->unsignedInteger('withdrawal_min_kobo')->default(50_000);          // ₦500
            $table->unsignedInteger('withdrawal_max_kobo')->default(3_000_000);       // ₦30,000
            $table->unsignedInteger('withdrawal_daily_max_kobo')->default(6_000_000); // ₦60,000
            $table->unsignedInteger('auto_approve_below_kobo')->default(1_000_000);   // ₦10,000

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('platform_rates');
    }
};
