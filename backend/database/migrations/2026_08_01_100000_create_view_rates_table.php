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
         * What a qualified story view is worth, and what it takes to earn one.
         *
         * One row, because there is exactly one answer to "what does a view pay
         * today" and a table that allowed two would need a rule for which wins.
         * These live here rather than in config/nelo.php because an
         * administrator has to be able to move them without a deploy — which is
         * the whole difference between this and the sync price.
         *
         * The business is charged `reward + fee`. That sum is never a column:
         * a third editable number is a third thing that can disagree with the
         * other two, and config/nelo.php already says why that matters — "a gap
         * here is money that exists on one side of the ledger and not the
         * other".
         */
        Schema::create('view_rates', function (Blueprint $table) {
            $table->id();

            /*
             * Off by default. Shipping this migration changes nothing until an
             * administrator turns it on, so a deploy can never start paying
             * people by accident.
             */
            $table->boolean('is_active')->default(false);

            // ₦2.00 to the user, ₦1.00 to Nelo. Kobo, like every other amount.
            $table->unsignedInteger('reward_kobo')->default(200);
            $table->unsignedInteger('platform_fee_kobo')->default(100);

            /*
             * How much of a story has to be watched before it pays.
             *
             * A percentage of the running time, then clamped. The clamp is what
             * makes long video workable at all: half of a 90-minute video is 45
             * minutes, which nobody will watch for ₦1, so the ceiling caps the
             * requirement at five minutes however long the video runs. The
             * floor stops a 4-second image paying out on a scroll-past.
             *
             * An integer percent rather than a fraction — this decides what gets
             * paid, and there are no floats anywhere near money here.
             */
            $table->unsignedTinyInteger('qualify_percent')->default(100);
            $table->unsignedSmallInteger('qualify_floor_seconds')->default(3);
            $table->unsignedSmallInteger('qualify_ceiling_seconds')->default(300);

            /*
             * The most one person can earn from views in a day. Without it the
             * platform's exposure is bounded only by how many stories exist,
             * and farming has no ceiling.
             */
            $table->unsignedInteger('daily_reward_cap_kobo')->default(20_000);

            /*
             * The window a view reward stays pending, mirroring the sync
             * reward's five days. It is a fraud-review window, not a payment
             * delay.
             */
            $table->unsignedSmallInteger('clearance_days')->default(5);

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('view_rates');
    }
};
