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
         * How much of a story was actually watched.
         *
         * Until now a view was binary: the row existed or it did not. That was
         * enough for a "reach" tile, and is nowhere near enough to pay for —
         * opening a story and closing it immediately would earn the same as
         * watching it.
         *
         * `viewed_at` already records when the story was first opened, so
         * nothing new is needed for that; it is what the elapsed-time sanity
         * check measures against.
         */
        Schema::table('story_views', function (Blueprint $table) {
            /*
             * Cumulative seconds, high-water mark. The app reports a total
             * rather than a delta so a dropped heartbeat costs nothing, and the
             * server only ever moves it up — a lower number is a resumed
             * playback, not a reason to take watch time away.
             */
            $table->unsignedInteger('watched_seconds')->default(0)->after('user_id');

            /*
             * When the watch threshold was met. Null means it never was.
             *
             * Separate from the reward row on purpose: this records that
             * somebody watched enough, which stays true whether or not there
             * was budget left to pay them.
             */
            $table->dateTime('qualified_at')->nullable()->after('watched_seconds');
        });
    }

    public function down(): void
    {
        Schema::table('story_views', function (Blueprint $table) {
            $table->dropColumn(['watched_seconds', 'qualified_at']);
        });
    }
};
