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
         * A posted story — the reel or image a merchant puts in Discover.
         *
         * Media lives at Bunny; this row is the record of what it is, who it
         * belongs to, and — the load-bearing part — WHEN IT DIES. An expired
         * story must become genuinely unreachable, not merely hidden, which is
         * why `expires_at` drives the signature on every playback URL rather
         * than only a WHERE clause on the feed.
         */
        Schema::create('stories', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();

            $table->string('kind');                  // video | image
            $table->string('caption', 200)->nullable();

            // Bunny Stream returns a GUID for video; Storage takes a path.
            // Exactly one of these is set.
            $table->string('bunny_video_id')->nullable()->unique();
            $table->string('storage_path')->nullable();
            $table->string('thumbnail_path')->nullable();

            $table->unsignedSmallInteger('duration_seconds')->default(5);

            // uploading → processing → ready → expired, or rejected.
            $table->string('status')->default('uploading');

            /*
             * User-generated video in a paid marketplace. Nothing reaches
             * Discover before it has been through here, and a takedown is a
             * change to this column rather than a deletion — the evidence has
             * to survive the removal.
             */
            $table->string('moderation_status')->default('pending');
            $table->string('moderation_note')->nullable();
            $table->datetime('moderated_at')->nullable();

            // Which plan paid for it, and therefore how long it runs:
            // free = 1 hour, pro/max = 24 hours.
            $table->string('plan_tier')->default('free');

            $table->datetime('published_at')->nullable();
            $table->datetime('expires_at')->nullable();
            $table->datetime('purged_at')->nullable();

            // Paid placement at the top of the feed.
            $table->datetime('pinned_until')->nullable();

            // Denormalised counters. The rows in story_views are the truth;
            // these exist so a feed of thirty stories is not thirty COUNTs.
            $table->unsignedInteger('view_count')->default(0);
            $table->unsignedInteger('reaction_count')->default(0);
            $table->unsignedInteger('share_count')->default(0);

            $table->timestamps();

            // The feed query: live, approved, newest first.
            $table->index(['status', 'moderation_status', 'expires_at']);
            $table->index(['business_id', 'status']);
        });

        Schema::create('story_views', function (Blueprint $table) {
            $table->id();
            $table->foreignId('story_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->datetime('viewed_at');

            // One view per person. A merchant paying for reach needs to know
            // how many people saw it, not how many times a scroll bounced.
            $table->unique(['story_id', 'user_id']);
        });

        Schema::create('story_reactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('story_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('emoji', 16);
            $table->timestamps();

            // One reaction per person; changing it replaces it.
            $table->unique(['story_id', 'user_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('story_reactions');
        Schema::dropIfExists('story_views');
        Schema::dropIfExists('stories');
    }
};
