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
         * A pending phone verification.
         *
         * The code is stored hashed. A plaintext OTP column is a password
         * column by another name: anyone with read access to the database,
         * or to a backup of it, could take over any account in the system.
         *
         * Attempts and sends are counted on the row rather than in the cache
         * so a cache flush cannot reset a lockout, and so the abuse is
         * visible to an administrator afterwards.
         */
        Schema::create('otp_challenges', function (Blueprint $table) {
            $table->id();
            $table->string('phone', 20)->index();
            $table->string('purpose');           // signup | login
            $table->string('code_hash');
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->unsignedTinyInteger('sends')->default(1);
            $table->datetime('last_sent_at');
            $table->datetime('expires_at');
            $table->datetime('consumed_at')->nullable();
            $table->datetime('locked_at')->nullable();
            $table->string('ip_address', 45)->nullable();

            // Which channel actually carried it — WhatsApp, SMS, or the log
            // driver. "I never got the code" is only answerable if you know
            // where it was sent.
            $table->string('delivered_via')->nullable();

            $table->timestamps();

            // The lookup the verify endpoint makes: newest live challenge.
            $table->index(['phone', 'consumed_at', 'expires_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('otp_challenges');
    }
};
