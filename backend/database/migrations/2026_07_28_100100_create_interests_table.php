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
         * One vocabulary, used with opposite intent by the two sides: the
         * customer picks what they want to hear about, the business picks who
         * it wants to reach. Kept in a table rather than a config array so a
         * category can be renamed without orphaning everyone who chose it.
         */
        Schema::create('interests', function (Blueprint $table) {
            $table->id();
            $table->string('slug')->unique();
            $table->string('name');
            $table->string('group')->nullable();
            $table->unsignedSmallInteger('position')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        /*
         * The consent boundary. Only a business whose category a customer has
         * chosen may ask to sync with them — user_interests_screen.dart:51,
         * and doc.md line 31. Lead search joins through this table, so an
         * empty set means the customer is unreachable, which is correct.
         */
        Schema::create('interest_user', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('interest_id')->constrained()->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['user_id', 'interest_id']);
            $table->index('interest_id');
        });

        // Who the business wants to reach — business_audience_screen.dart.
        Schema::create('business_interest', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('interest_id')->constrained()->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['business_id', 'interest_id']);
            $table->index('interest_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('business_interest');
        Schema::dropIfExists('interest_user');
        Schema::dropIfExists('interests');
    }
};
