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
         * One account per phone number.
         *
         * A business profile is an attached record (see `businesses`), not a
         * separate account, so "Switch to business" in Settings is a change of
         * active profile rather than a second identity to verify.
         *
         * There is no password: the phone number is the identity and an OTP
         * proves control of it. Administrators live in their own table, so no
         * marketplace account can ever be escalated into one.
         */
        Schema::create('users', function (Blueprint $table) {
            $table->id();

            // E.164, normalised on the way in. Unique, because it is the login.
            $table->string('phone', 20)->unique();
            $table->datetime('phone_verified_at')->nullable();

            $table->string('name')->nullable();
            $table->string('gender')->nullable();
            $table->date('dob')->nullable();
            $table->string('bio', 280)->nullable();
            $table->string('avatar_path')->nullable();

            // Primary targeting axis for businesses paying per sync.
            $table->string('state')->nullable();
            $table->string('lga')->nullable();
            $table->index(['state', 'lga']);

            // Which dashboard this account is currently using.
            $table->string('active_profile')->default('customer');

            /*
             * Customer-side switches from the Settings screen. Both are
             * consent controls, not preferences: with `allow_syncing` off the
             * account must not appear in any business lead search at all.
             */
            $table->boolean('allow_syncing')->default(true);
            $table->boolean('pause_earnings')->default(false);

            // False means the device cannot complete a sync, so the account
            // must be excluded from lead search — a business would be paying
            // for a connection that cannot be made.
            $table->boolean('contact_permission')->default(false);
            $table->boolean('notification_permission')->default(false);

            $table->datetime('last_active_at')->nullable();
            $table->datetime('suspended_at')->nullable();
            $table->string('suspension_reason')->nullable();

            // Set when an erasure request is honoured. The row survives with
            // its PII nulled, because the ledger it is referenced from must
            // not develop holes. See the NDPA notes in the plan.
            $table->datetime('anonymised_at')->nullable();

            $table->rememberToken();
            $table->timestamps();

            $table->index('allow_syncing');
            $table->index('last_active_at');
        });

        Schema::create('sessions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->foreignId('user_id')->nullable()->index();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->longText('payload');
            $table->integer('last_activity')->index();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('users');
        Schema::dropIfExists('sessions');
    }
};
