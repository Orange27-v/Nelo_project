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
         * The budget behind one story.
         *
         * A story without one is an ordinary post that pays nobody; a story
         * with one pays every qualified viewer until the money runs out. One
         * per story, because "how much is left" has to have a single answer.
         */
        Schema::create('story_campaigns', function (Blueprint $table) {
            $table->id();

            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('story_id')->unique()->constrained()->cascadeOnDelete();

            /*
             * What was funded, and what has been committed against it.
             *
             * `spent_kobo` moves the moment a view qualifies, not when the
             * reward later clears. Waiting for clearance would let five days of
             * views commit against a budget that is already gone.
             */
            $table->unsignedBigInteger('budget_kobo');
            $table->unsignedBigInteger('spent_kobo')->default(0);

            // Optional pacing, so a week's budget is not spent in an hour.
            $table->unsignedBigInteger('daily_budget_kobo')->nullable();

            /*
             * The rate this campaign was funded at.
             *
             * Snapshotted for the same reason `rewards.sync_price_kobo` is: an
             * administrator moving the rate must change what the next campaign
             * costs, never rewrite what this business already agreed to pay.
             */
            $table->unsignedInteger('reward_kobo');
            $table->unsignedInteger('platform_fee_kobo');

            // draft | active | paused | exhausted | ended
            $table->string('status')->default('draft');

            $table->dateTime('starts_at')->nullable();
            $table->dateTime('ends_at')->nullable();

            /*
             * Set when whatever was left of the hold went back to the merchant.
             * Guards the release: returning a remainder twice would mint money.
             */
            $table->dateTime('settled_at')->nullable();

            $table->timestamps();

            // The feed asks "which campaigns can still pay" on every load.
            $table->index(['status', 'ends_at']);
            $table->index(['business_id', 'status']);
        });

        /*
         * One qualified view, and what it owes.
         *
         * Deliberately not a row in `rewards`. That table carries a unique index
         * on (user_id, business_id) which *is* R5 — "one reward per business,
         * ever" — and a viewer is expected to be paid for many stories from the
         * same business. Widening that index to fit view rewards would quietly
         * dismantle the rule the sync product rests on.
         */
        Schema::create('story_view_rewards', function (Blueprint $table) {
            $table->id();

            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('campaign_id')->constrained('story_campaigns')->cascadeOnDelete();

            /*
             * The view that earned it. Unique, so a replayed heartbeat that
             * somehow got past the qualification check still cannot open a
             * second reward for the same view.
             */
            $table->foreignId('story_view_id')->unique()->constrained('story_views')->cascadeOnDelete();

            $table->unsignedBigInteger('amount_kobo');
            $table->unsignedBigInteger('platform_fee_kobo');

            // pending | cleared | forfeited
            $table->string('status')->default('pending');

            $table->dateTime('clears_at');
            $table->dateTime('cleared_at')->nullable();

            $table->timestamps();

            // The sweeper's query, and nothing else.
            $table->index(['status', 'clears_at']);

            // "What has this person earned from views today", for the daily cap.
            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('story_view_rewards');
        Schema::dropIfExists('story_campaigns');
    }
};
