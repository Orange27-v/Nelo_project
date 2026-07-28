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
         * A recorded acceptance. Mirrors `LegalConsent` on the client.
         *
         * Version and timestamp are the parts that matter: proving someone
         * agreed is worthless without proving *what* they agreed to and
         * *when*. `document_id` is a stable key ('terms.user') that is never
         * renamed — a consent pointing at a renamed id proves nothing.
         *
         * Append-only. A withdrawal of consent is a new row with a
         * `withdrawn_at`, never an update that erases what was agreed.
         */
        Schema::create('consents', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('document_id');
            $table->string('version');
            $table->string('audience');           // user | business
            $table->datetime('accepted_at');
            $table->datetime('withdrawn_at')->nullable();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'document_id', 'version']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('consents');
    }
};
