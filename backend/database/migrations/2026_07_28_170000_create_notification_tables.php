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
         * The inbox.
         *
         * Laravel's own shape, so `Notifiable` and the database channel work
         * without a custom driver — but with an `audience` column added,
         * because one account can hold both profiles and a merchant must not
         * open their dashboard to "your reward cleared".
         */
        Schema::create('notifications', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('type');
            $table->morphs('notifiable');
            $table->text('data');

            // customer | business. Which side of the account this is for.
            $table->string('audience')->default('customer');

            $table->datetime('read_at')->nullable();
            $table->timestamps();

            // Named explicitly: the generated name from four columns runs
            // past MySQL's 64-character identifier limit.
            //
            // The inbox query: mine, for this profile, newest first.
            $table->index(
                ['notifiable_type', 'notifiable_id', 'audience', 'created_at'],
                'notifications_inbox_index',
            );

            // The badge count.
            $table->index(
                ['notifiable_type', 'notifiable_id', 'read_at'],
                'notifications_unread_index',
            );
        });

        /*
         * Where to push.
         *
         * One row per device rather than one token per user: people have a
         * phone and a tablet, and replacing the token on every login would
         * silence whichever device they used second.
         */
        Schema::create('push_tokens', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            // FCM registration tokens are long and rotate on their own.
            $table->string('token', 512);

            $table->string('platform');            // android | ios
            $table->string('device_name')->nullable();

            /*
             * Tokens go stale — an app reinstall, a restore onto a new phone,
             * a cleared cache — and FCM answers with `UNREGISTERED`. Counting
             * failures lets a token be retired rather than retried forever.
             */
            $table->unsignedSmallInteger('failure_count')->default(0);
            $table->datetime('last_used_at')->nullable();

            $table->timestamps();

            // The same token can only belong to one account. A shared device
            // where somebody signs in after somebody else must not send the
            // first person's notifications to the second.
            $table->unique('token');

            $table->index(['user_id', 'platform']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('push_tokens');
        Schema::dropIfExists('notifications');
    }
};
