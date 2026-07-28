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
         * An ask, from one side to the other, that has not been answered yet.
         *
         * A request is not a connection. Nothing is charged, nothing is
         * earned, and no phone number changes hands until it is accepted —
         * acceptance is the consent the whole product rests on.
         */
        Schema::create('sync_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            // Who asked. The other side is the one who answers.
            $table->string('initiator');                  // business | customer

            /*
             * R7 — only the customer side earns.
             *
             * Stored per request rather than inferred, and with no default in
             * the code that writes it. Both sides share one sync flow, and
             * either default would eventually pay the wrong party silently.
             * A business-to-business sync sets this false.
             */
            $table->boolean('opens_reward');

            $table->string('status')->default('pending'); // pending|accepted|declined|cancelled|expired
            $table->datetime('requested_at');
            $table->datetime('responded_at')->nullable();
            $table->datetime('expires_at')->nullable();

            // Which story or screen the request came from, so a merchant can
            // see which content produced connections. Feeds ReelInsight.syncs.
            $table->nullableMorphs('source');

            $table->timestamps();

            /*
             * One open ask per pair. A merchant cannot spam a customer by
             * requesting repeatedly, and a customer sees one card rather than
             * forty.
             */
            $table->unique(['business_id', 'user_id']);
            $table->index(['user_id', 'status']);
            $table->index(['business_id', 'status']);
        });

        /*
         * The evidence that a phone number was shared, and on what basis.
         *
         * Under the NDPA this row is what proves a disclosure was consented.
         * Without it you cannot answer a regulator, and you cannot answer a
         * customer asking who has their number. Append-only.
         */
        Schema::create('contact_disclosures', function (Blueprint $table) {
            $table->id();

            // Whose number was disclosed, and who received it.
            $table->morphs('subject');
            $table->morphs('recipient');

            $table->foreignId('connection_id')->constrained()->restrictOnDelete();

            // Why this was lawful. One value today; naming it means a future
            // basis cannot be added without saying so.
            $table->string('basis')->default('mutual_sync');

            $table->datetime('disclosed_at');
            $table->datetime('created_at')->nullable();

            $table->index(['subject_type', 'subject_id', 'disclosed_at']);
        });

        /*
         * A report against a connection, from either side.
         *
         * Feeds the admin review queue (doc.md:1934). Kept separate from the
         * connection so a connection can be flagged more than once, by more
         * than one person, without overwriting the first report.
         */
        Schema::create('connection_flags', function (Blueprint $table) {
            $table->id();
            $table->foreignId('connection_id')->constrained()->cascadeOnDelete();

            // Which account raised it.
            $table->foreignId('reported_by')->constrained('users')->cascadeOnDelete();
            $table->string('reporter_side');              // customer | business

            $table->string('reason');
            $table->text('detail')->nullable();

            $table->string('status')->default('open');    // open|upheld|dismissed
            $table->datetime('resolved_at')->nullable();
            $table->text('resolution_note')->nullable();

            $table->timestamps();

            $table->index(['status', 'created_at']);
            $table->unique(['connection_id', 'reported_by']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('connection_flags');
        Schema::dropIfExists('contact_disclosures');
        Schema::dropIfExists('sync_requests');
    }
};
