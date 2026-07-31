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
         * The oldest build of the app still allowed to run.
         *
         * One row per platform rather than a list: there is exactly one truth
         * about what the oldest supported Android build is, and a table that
         * allowed two would need a rule for which one wins.
         *
         * Everything defaults to blocking nobody. Shipping this migration
         * changes nothing until an administrator deliberately raises the floor.
         */
        Schema::create('app_requirements', function (Blueprint $table) {
            $table->id();

            // android | ios. Unique, because it is the key.
            $table->string('platform')->unique();

            /*
             * The hard floor, compared against the running build number —
             * versionCode on Android, CFBundleVersion on iOS. An integer that
             * only ever goes up, so the comparison is a total order with
             * nothing to parse. Zero blocks nobody.
             */
            $table->unsignedInteger('min_build')->default(0);

            // The soft nudge. A build below this is asked, not told.
            $table->unsignedInteger('latest_build')->nullable();

            // For people to read — "1.4.0". Never compared against anything.
            $table->string('latest_version')->nullable();

            /*
             * Where the update is. Nullable on purpose: there is no Apple
             * Developer account yet, so iOS has nowhere to send anybody, and
             * the gate has to render sensibly without a button.
             */
            $table->string('store_url')->nullable();

            // Optional wording. The app has its own if these are null.
            $table->string('title')->nullable();
            $table->text('message')->nullable();

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('app_requirements');
    }
};
