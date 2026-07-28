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
         * Administrators, in their own table.
         *
         * Deliberately NOT a flag on `users`. A marketplace account that can
         * be escalated into an administrator is one compromised phone number
         * away from someone approving their own payouts. There is no path
         * from one table to the other.
         */
        Schema::create('admins', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('email')->unique();
            $table->string('password');

            // support < finance < owner. Only finance and above may release
            // money; only an owner may create another administrator.
            $table->string('role')->default('support');

            $table->datetime('last_login_at')->nullable();
            $table->datetime('disabled_at')->nullable();
            $table->rememberToken();
            $table->timestamps();
        });

        /*
         * A data-subject request under the NDPA.
         *
         * Both kinds are tracked the same way, because both have a clock on
         * them and both need to be answerable months later: "we did erase it"
         * is not a claim you can make from an absence of records.
         */
        Schema::create('data_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();

            $table->string('kind');                    // export | erasure
            $table->string('status')->default('pending'); // pending|completed|refused

            $table->datetime('requested_at');
            $table->datetime('completed_at')->nullable();
            $table->string('refusal_reason')->nullable();

            // Where the export landed, and for how long it is downloadable.
            $table->string('export_path')->nullable();
            $table->datetime('export_expires_at')->nullable();

            $table->timestamps();

            $table->index(['status', 'requested_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('data_requests');
        Schema::dropIfExists('admins');
    }
};
