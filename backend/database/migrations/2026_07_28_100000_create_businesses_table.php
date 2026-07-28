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
         * The merchant side of an account.
         *
         * One per user at most — `user_id` is unique. A person running two
         * businesses needs two accounts, which is the honest answer: the
         * wallet, the spend and the verification tier all belong to the
         * business, not to the person.
         */
        Schema::create('businesses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();

            $table->string('name');
            $table->string('category');
            $table->string('tagline')->nullable();
            $table->text('description')->nullable();
            $table->string('email')->nullable();
            $table->string('phone', 20)->nullable();

            $table->string('address')->nullable();
            $table->string('state')->nullable();
            $table->string('lga')->nullable();

            $table->string('logo_path')->nullable();
            $table->json('working_hours')->nullable();

            /*
             * Free tier is granted on approval; the paid tiers are bought.
             * Verification raises visibility in Discover, so it is a
             * commercial lever and must be admin-controlled — never a
             * self-service flag.
             */
            $table->string('verification_tier')->default('none');
            $table->datetime('verified_at')->nullable();

            // Business-to-business syncing, off by default: a merchant who has
            // not asked to be marketed to should not be in the lead pool.
            $table->boolean('allow_business_sync')->default(false);

            $table->datetime('suspended_at')->nullable();
            $table->string('suspension_reason')->nullable();
            $table->timestamps();

            $table->index(['state', 'lga']);
            $table->index('category');
            $table->index('verification_tier');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('businesses');
    }
};
